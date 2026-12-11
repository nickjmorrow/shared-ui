#!/usr/bin/env python3
"""Keeps the apps on SharedUI: which version each is on, moving them to the newest tag, and adopting a new app.

Run through the wrappers: scripts/app-versions, scripts/update-apps, scripts/sync-check, scripts/adopt. Standard
library only. The apps are listed in scripts/apps.json, each a folder beside this checkout (../<dir>); "root" is the
folder inside it that holds the app's scripts/check, when that isn't the repo's top.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import functools
import signal
import tempfile

print = functools.partial(print, flush=True)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
URL = "https://github.com/nickjmorrow/shared-ui"
URL_RE = re.escape(URL)


# MARK: helpers

def run(args, cwd=None, check=True, capture=True, timeout=None):
    # Its own process group, so a timeout kills the whole build (xcodebuild and its children), not just the script.
    proc = subprocess.Popen(args, cwd=cwd, text=True, start_new_session=True,
                            stdout=subprocess.PIPE if capture else None, stderr=subprocess.PIPE if capture else None)
    try:
        out, err = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(proc.pid, signal.SIGKILL)
        proc.communicate()
        raise
    result = subprocess.CompletedProcess(args, proc.returncode, out, err)
    if check and result.returncode != 0:
        raise RuntimeError(f"{' '.join(args)} failed: {(result.stderr or result.stdout).strip()[:300]}")
    return result


def git(app, *args, check=True):
    return run(["git", "-C", app, *args], check=check).stdout.strip()


def vkey(version):
    return tuple(int(p) for p in re.findall(r"\d+", version or "0"))


def apps():
    with open(os.path.join(HERE, "apps.json")) as f:
        listed = json.load(f)
    parent = os.path.dirname(ROOT)
    return [dict(a, path=os.path.join(parent, a["dir"]), root=os.path.join(parent, a["dir"], a.get("root", "")))
            for a in listed]


def pick(names):
    every = apps()
    if not names:
        return every
    by = {a["id"]: a for a in every} | {a["dir"]: a for a in every}
    missing = [n for n in names if n not in by]
    if missing:
        sys.exit(f"Not in scripts/apps.json: {', '.join(missing)}")
    return [by[n] for n in names]


def latest_tag():
    tags = git(ROOT, "tag", "--list").split()
    tags = [t for t in tags if re.fullmatch(r"\d+\.\d+\.\d+", t)]
    return max(tags, key=vkey)


def tag_commit(tag):
    return git(ROOT, "rev-list", "-n", "1", tag)


# MARK: reading and writing pins

def tracked(app, name):
    files = git(app, "ls-files").splitlines()
    return [f for f in files if os.path.basename(f) == name]


def manifest_pins(app):
    """(file, kind, version) for every place the app names a SharedUI version: Package.swift and project.yml."""
    pins = []
    for rel in tracked(app, "Package.swift"):
        text = open(os.path.join(app, rel)).read()
        for m in re.finditer(r'\.package\(\s*url:\s*"' + URL_RE + r'(?:\.git)?"\s*,\s*(from|exact):\s*"([^"]+)"', text):
            pins.append((rel, m.group(1), m.group(2)))
    for rel in tracked(app, "project.yml"):
        lines = open(os.path.join(app, rel)).read().splitlines()
        for i, line in enumerate(lines):
            m = re.search(r"\{\s*url:\s*" + URL_RE + r"\s*,\s*(from|exactVersion|minorVersion|majorVersion):\s*\"?([\d.]+)\"?", line)
            if m:
                pins.append((rel, m.group(1), m.group(2)))
                continue
            if re.search(r"^\s*url:\s*" + URL_RE + r"\s*$", line):
                for nxt in lines[i + 1:i + 4]:
                    m = re.search(r"^\s*(from|exactVersion|minorVersion|majorVersion|version):\s*\"?([\d.]+)\"?", nxt)
                    if m:
                        pins.append((rel, m.group(1), m.group(2)))
                        break
    return pins


def resolved_pins(app):
    pins = []
    for rel in tracked(app, "Package.resolved"):
        try:
            data = json.load(open(os.path.join(app, rel)))
        except ValueError:
            continue
        for pin in data.get("pins", []) or data.get("object", {}).get("pins", []):
            if pin.get("identity") == "shared-ui" or pin.get("package") == "shared-ui":
                pins.append((rel, pin["state"].get("version")))
    return pins


TEMPLATE = os.path.join(ROOT, "templates/check")


def check_kind(root):
    """'template' when the app's scripts/check is this checkout's templates/check, 'old template' when it is an
    earlier one, 'own' when the app still has a hand-written check, None when it has none."""
    path = os.path.join(root, "scripts/check")
    if not os.path.exists(path):
        return None
    text = open(path).read()
    if text == open(TEMPLATE).read():
        return "template"
    return "old template" if "shared-ui's templates/check" in text else "own"


def status(app, root=None):
    """What an app is on: the lowest version its manifests ask for, or None when it doesn't use SharedUI."""
    manifests = manifest_pins(app)
    resolved = resolved_pins(app)
    version = min((v for _, _, v in manifests), key=vkey) if manifests else None
    return {"version": version, "manifests": manifests, "resolved": resolved, "check": check_kind(root or app)}


def write_pins(app, version, revision):
    """Moves every SharedUI pin in the app to `version`. Returns the files changed."""
    changed = []
    for rel in tracked(app, "Package.swift"):
        path = os.path.join(app, rel)
        text = open(path).read()
        new = re.sub(r'(\.package\(\s*url:\s*"' + URL_RE + r'(?:\.git)?"\s*,\s*(?:from|exact):\s*")[^"]+(")',
                     lambda m: m.group(1) + version + m.group(2), text)
        if new != text:
            open(path, "w").write(new)
            changed.append(rel)
    for rel in tracked(app, "project.yml"):
        path = os.path.join(app, rel)
        lines = open(path).read().split("\n")
        out, touched, after_url = [], False, 0
        for line in lines:
            new = re.sub(r"(\{\s*url:\s*" + URL_RE + r"\s*,\s*(?:from|exactVersion|minorVersion|majorVersion):\s*\"?)[\d.]+",
                         lambda m: m.group(1) + version, line)
            if after_url and new == line:
                new = re.sub(r"^(\s*(?:from|exactVersion|minorVersion|majorVersion|version):\s*\"?)[\d.]+",
                             lambda m: m.group(1) + version, line)
                # The first version key after the url is the pin, changed or not: stop there.
                is_key = re.match(r"^\s*(?:from|exactVersion|minorVersion|majorVersion|version):", line)
                after_url = 0 if is_key else after_url - 1
            if re.search(r"^\s*url:\s*" + URL_RE + r"\s*$", line):
                after_url = 3
            touched |= new != line
            out.append(new)
        if touched:
            open(path, "w").write("\n".join(out))
            changed.append(rel)
    for rel in tracked(app, "Package.resolved"):
        path = os.path.join(app, rel)
        text = open(path).read()
        m = re.search(r'"identity"\s*:\s*"shared-ui"', text)
        if not m:
            continue
        end = text.find("}", text.find('"state"', m.end()))
        block = text[m.end():end]
        block = re.sub(r'("revision"\s*:\s*")[0-9a-f]+(")', lambda x: x.group(1) + revision + x.group(2), block)
        block = re.sub(r'("version"\s*:\s*")[^"]+(")', lambda x: x.group(1) + version + x.group(2), block)
        new = text[:m.end()] + block + text[end:]
        if new != text:
            open(path, "w").write(new)
            changed.append(rel)
    return changed


ALLOW_HEADER = ("# Lint and format suppressions this app permits, one per line:\n#   file | directive | reason\n"
                "# A file the SharedUI rules cannot apply to: file | exclude | reason   (no comment in the code)\n"
                "# SharedUI's lint fails on any swiftlint:disable or swiftformat:disable in app code that is not listed here,\n"
                "# and on any line here that is no longer in the code.\n")


# Untracked files that mean a chat is mid-change; drafts, build output and agent worktrees don't count.
SOURCE_RE = re.compile(r"\.(swift|ya?ml|resolved|xcconfig|plist|entitlements)$|(^|/)lint/")
SKIP_RE = re.compile(r"(^|/)(\.claude|\.build|build[^/]*|DerivedData)/|\.noindex/")


def new_files(app):
    """Untracked files git doesn't ignore: a chat's work in progress, or leftovers to clean after a failed bump."""
    return set(git(app, "ls-files", "--others", "--exclude-standard").splitlines())


def revert(app, tracked, created=()):
    """Puts back only what this script touched: the tracked files it changed (unstaged and checked out again) and the
    files it created (removed). Anything else in the tree, an app chat's work in progress included, is left alone."""
    if tracked:
        git(app, "reset", "-q", "--", *tracked, check=False)
        git(app, "checkout", "--", *tracked, check=False)
    for rel in created:
        path = os.path.join(app, rel)
        if os.path.isfile(path) or os.path.islink(path):
            os.remove(path)


def tree_state(app):
    return set(git(app, "status", "--porcelain").splitlines())


def leftovers(app, before):
    """What the check changed in the tree besides this script's own files, to say so (never to undo: it could be a
    chat's work). Files already changed or untracked before it ran don't count."""
    return sorted(line[2:].strip() for line in tree_state(app) - before)  # git() strips the first line's leading space


def busy(app):
    """Why the app can't be touched now, or None. A chat mid-build shows as changed files or unpushed commits."""
    if not os.path.isdir(os.path.join(app, ".git")):
        return "not a git checkout"
    if git(app, "status", "--porcelain", "--untracked-files=no"):
        return "busy: uncommitted changes"
    source = [f for f in new_files(app) if SOURCE_RE.search(f) and not SKIP_RE.search(f)]
    if source:
        return f"busy: new source not yet committed ({source[0]}{' …' if len(source) > 1 else ''})"
    branch = git(app, "rev-parse", "--abbrev-ref", "HEAD")
    if branch != "main":
        return f"busy: on branch {branch}"
    if not has_origin(app):
        return None  # a local-only repo: nothing to be ahead of or behind
    if run(["git", "-C", app, "fetch", "-q", "origin"], check=False).returncode != 0:
        return "could not fetch origin"
    ahead, behind = git(app, "rev-list", "--left-right", "--count", "main...origin/main", check=False).split() or ["0", "0"]
    if ahead != "0":
        return f"busy: {ahead} unpushed commit(s)"
    if behind != "0":
        return f"busy: {behind} commit(s) behind origin"
    return None


def has_origin(app):
    return "origin" in git(app, "remote").split()


def first_error(log):
    for line in log.splitlines():
        if re.search(r"error:|✘|FAIL|Failed|failed|fatal", line) and "0 failed" not in line:
            return line.strip()[:200]
    lines = [l for l in log.splitlines() if l.strip()]
    return lines[-1].strip()[:200] if lines else "no output"


# MARK: commands

def cmd_status(args):
    rows = []
    latest = latest_tag()
    for a in pick(args.apps):
        s = status(a["path"], a["root"]) if os.path.isdir(a["path"]) else {"version": None, "manifests": [], "resolved": [], "check": None}
        rows.append((a, s))
    if args.json:
        print(json.dumps({"sharedUiLatest": latest, "apps": {a["id"]: (s["version"] or "none") for a, s in rows}}, indent=2))
        return 0
    print(f"Newest SharedUI: {latest}\n")
    print(f"{'app':<14} {'pins':<8} {'resolved':<9} {'check':<13} note")
    for a, s in rows:
        resolved = ",".join(sorted({v for _, v in s["resolved"] if v})) or "-"
        notes = []
        versions = {v for _, _, v in s["manifests"]}
        if len(versions) > 1:
            notes.append("pins disagree: " + ", ".join(f"{f} {v}" for f, _, v in s["manifests"]))
        if s["version"] and s["check"] != "template":
            notes.append("check not synced")
        if not s["version"]:
            notes.append(a.get("note", "not on SharedUI"))
        elif vkey(s["version"]) < vkey(latest):
            notes.append("behind")
        print(f"{a['id']:<14} {s['version'] or 'none':<8} {resolved:<9} {s['check'] or '-':<13} {'; '.join(notes)}")
    return 0


def refresh_ignored_resolved(app, changed):
    """A Package.resolved that git ignores sits beside a bumped Package.swift: it can't be committed, so resolve it
    again locally (only the shared-ui pin moves), or a check that keeps to the resolved file fails on it."""
    for rel in changed:
        if os.path.basename(rel) != "Package.swift":
            continue
        folder = os.path.join(app, os.path.dirname(rel))
        resolved = os.path.join(folder, "Package.resolved")
        if os.path.exists(resolved) and not git(app, "ls-files", "--", os.path.relpath(resolved, app)):
            run(["swift", "package", "--package-path", folder, "update", "shared-ui"], timeout=600)


def cmd_update(args):
    target = args.to or latest_tag()
    revision = tag_commit(target)
    failed = False
    for a in pick(args.apps):
        app, name = a["path"], a["id"]
        if not os.path.isdir(app):
            print(f"{name:<14} skipped: no folder at {app}")
            continue
        try:
            s = status(app)
        except (OSError, UnicodeDecodeError) as e:
            failed = True
            print(f"{name:<14} skipped: can't read its manifests ({e})")
            continue
        before = s["version"]
        if not before:
            print(f"{name:<14} skipped: not on SharedUI (scripts/adopt first)")
            continue
        if vkey(before) > vkey(target):
            print(f"{name:<14} {before} skipped: newer than {target} (update-apps never moves an app back)")
            continue
        if vkey(before) >= vkey(target) and all(v == target for _, v in s["resolved"]):
            print(f"{name:<14} {before} already current")
            continue
        why = f"on hold: {a['hold']}" if a.get("hold") else busy(app)
        if why:
            print(f"{name:<14} {before} skipped, {why}")
            continue
        if args.dry_run:
            files = [f for f, _, _ in s["manifests"]] + [f for f, _ in s["resolved"]]
            print(f"{name:<14} {before} → {target} would change: {', '.join(sorted(set(files)))}; then run scripts/check{' --fast' if args.fast else ''}")
            continue
        pinned = sorted({f for f, _, _ in s["manifests"]} | {f for f, _ in s["resolved"]})
        before_tree = tree_state(app)
        changed = []
        try:
            changed = write_pins(app, target, revision)
            refresh_ignored_resolved(app, changed)
            check = [os.path.join(a["root"], "scripts/check")] + (["--fast"] if args.fast else [])
            result = run(check, cwd=a["root"], check=False, timeout=args.timeout)
            log, ok = (result.stdout or "") + (result.stderr or ""), result.returncode == 0
        except subprocess.TimeoutExpired:
            log, ok = f"scripts/check took over {args.timeout} s", False
        except Exception as e:  # a failed lint sync or an unreadable file: revert this app and go on to the next
            log, ok = f"error: {e}", False
        logfile = os.path.join(tempfile.gettempdir(), f"update-apps-{name}.log")
        open(logfile, "w").write(log)
        if not ok:
            failed = True
            revert(app, pinned)
            print(f"{name:<14} {before} → {target} FAIL (reverted): {first_error(log)}  [log: {logfile}]")
            continue
        line = f"{name:<14} {before} → {target} pass"
        if args.commit:
            if has_origin(app) and not git(app, "config", "user.email").endswith("users.noreply.github.com"):
                print(line + "; not committed: the commit email is not a GitHub no-reply address (bump left in the tree)")
                failed = True
                continue
            if not changed:
                print(line + "; nothing to commit: no pin it can move (a branch or path pin?)")
                continue
            # Bump only: the version pins and the resolved files, nothing else.
            try:
                git(app, "add", "--", *changed)
                git(app, "commit", "-q", "-m", f"Move to SharedUI {target}, bump only (shared-ui's scripts/update-apps; scripts/check passes)")
            except RuntimeError as e:  # a hook refused it, say: put the app back and go on
                revert(app, pinned)
                failed = True
                print(line + f"; NOT COMMITTED (reverted): {str(e)[:160]}")
                continue
            line += f"; committed {git(app, 'rev-parse', '--short', 'HEAD')}"
            left = leftovers(app, before_tree)
            if left:
                line += f"; the check left {len(left)} change(s) in the tree, not committed ({left[0]}{' …' if len(left) > 1 else ''})"
            if not has_origin(app):
                print(line + "; not pushed: a local-only repo")
                continue
            push = run(["git", "-C", app, "push", "-q", "origin", "main"], check=False)
            if push.returncode != 0:
                failed = True
                line += f"; PUSH FAILED: {push.stderr.strip()[:120]}"
        else:
            line += " (not committed: pass --commit)"
        print(line)
    return 1 if failed else 0


def commit_and_push(app, paths, message):
    """Commits `paths` (and nothing else staged) and pushes when the repo has an origin. Returns a line's tail."""
    git(app, "add", "-A", "--", *[p for p in paths if os.path.exists(os.path.join(app, p)) or git(app, "ls-files", "--", p)])
    git(app, "commit", "-q", "-m", message)
    tail = f"committed {git(app, 'rev-parse', '--short', 'HEAD')}"
    if not has_origin(app):
        return tail + "; not pushed: a local-only repo"
    push = run(["git", "-C", app, "push", "-q", "origin", "main"], check=False)
    return tail if push.returncode == 0 else tail + f"; PUSH FAILED: {push.stderr.strip()[:120]}"


def cmd_sync_check(args):
    """Puts templates/check into each app as scripts/check (its own steps stay in scripts/check.conf), takes out the
    old copied lint folder, runs the new check, and with --commit commits each app that passes."""
    template = open(TEMPLATE).read()
    failed = False
    for a in pick(args.apps):
        app, root, name = a["path"], a["root"], a["id"]
        rel_root = os.path.relpath(root, app)
        prefix = "" if rel_root == "." else rel_root + "/"
        if not os.path.isdir(app) or not status(app)["version"]:
            print(f"{name:<14} skipped: not on SharedUI")
            continue
        old_lint = [f for f in git(app, "ls-files", "--", f"{prefix}lint/shared-ui").splitlines() if f]
        if check_kind(root) == "template" and not old_lint:
            print(f"{name:<14} already synced")
            continue
        why = f"on hold: {a['hold']}" if a.get("hold") else busy(app)
        if why:
            print(f"{name:<14} skipped, {why}")
            continue
        if not os.path.exists(os.path.join(root, "scripts/check.conf")):
            failed = True
            print(f"{name:<14} needs {prefix}scripts/check.conf first (its own steps; see templates/check's header)")
            continue
        if args.dry_run:
            print(f"{name:<14} would replace {prefix}scripts/check, remove {len(old_lint)} copied lint file(s), run it")
            continue
        own = [f"{prefix}scripts/check"] + ([f"{prefix}lint/shared-ui"] if old_lint else [])
        before_tree = tree_state(app)
        created = []
        open(os.path.join(root, "scripts/check"), "w").write(template)
        os.chmod(os.path.join(root, "scripts/check"), 0o755)
        if old_lint:
            git(app, "rm", "-r", "-q", "--", f"{prefix}lint/shared-ui")
        allow = os.path.join(root, "lint/suppressions.allow")
        if not os.path.exists(allow):
            os.makedirs(os.path.dirname(allow), exist_ok=True)
            open(allow, "w").write(ALLOW_HEADER)
            created.append(f"{prefix}lint/suppressions.allow")
        try:
            result = run([os.path.join(root, "scripts/check")] + ([args.mode] if args.mode else []), cwd=root,
                         check=False, timeout=args.timeout)
            log, ok = (result.stdout or "") + (result.stderr or ""), result.returncode == 0
        except subprocess.TimeoutExpired:
            log, ok = f"scripts/check took over {args.timeout} s", False
        logfile = os.path.join(tempfile.gettempdir(), f"sync-check-{name}.log")
        open(logfile, "w").write(log)
        if not ok:
            failed = True
            revert(app, own, created)
            print(f"{name:<14} FAIL (put back; check.conf kept): {first_error(log)}  [log: {logfile}]")
            continue
        line = f"{name:<14} pass"
        if args.commit:
            try:
                line += "; " + commit_and_push(app, [*own, f"{prefix}scripts/check.conf", *created],
                                               "scripts/check is shared-ui's templates/check, its own steps in "
                                               "scripts/check.conf; SharedUI's lint runs from the package at the pinned "
                                               "revision, not a copy")
            except RuntimeError as e:  # a hook refused it, say: put the app back and go on
                revert(app, own, created)
                git(app, "reset", "-q", "--", f"{prefix}scripts/check.conf", check=False)
                failed = True
                print(line + f"; NOT COMMITTED (put back): {str(e)[:160]}")
                continue
            left = leftovers(app, before_tree)
            if left:
                line += f"; the check left {len(left)} change(s) in the tree ({left[0]}{' …' if len(left) > 1 else ''})"
        print(line)
    return 1 if failed else 0


INSTALL_TEMPLATE = os.path.join(ROOT, "templates/install-mac")


def cmd_sync_install(args):
    """Puts templates/install-mac into each Mac app as scripts/install-mac (its build step stays in
    scripts/install-mac.conf), checks that the conf defines mac_build, and with --commit commits it. Never installs
    anything: run scripts/install-mac in the app for that."""
    template = open(INSTALL_TEMPLATE).read()
    failed = False
    for a in pick(args.apps):
        app, root, name = a["path"], a["root"], a["id"]
        prefix = "" if os.path.relpath(root, app) == "." else os.path.relpath(root, app) + "/"
        if not a.get("mac"):
            print(f"{name:<14} skipped: no Mac app")
            continue
        target = os.path.join(root, "scripts/install-mac")
        rel_target, rel_conf = f"{prefix}scripts/install-mac", f"{prefix}scripts/install-mac.conf"
        existed = bool(git(app, "ls-files", "--", rel_target))
        conf_tracked = bool(git(app, "ls-files", "--", rel_conf))
        if os.path.exists(target) and not existed:
            failed = True
            print(f"{name:<14} skipped: an untracked {rel_target} is there (someone's work?); commit or move it first")
            continue
        if os.path.exists(target) and open(target).read() == template and conf_tracked:
            print(f"{name:<14} already synced")
            continue
        why = f"on hold: {a['hold']}" if a.get("hold") else (None if args.with_changes else busy(app))
        if why:
            print(f"{name:<14} skipped, {why}")
            continue
        conf = os.path.join(root, "scripts/install-mac.conf")
        if not os.path.exists(conf):
            failed = True
            print(f"{name:<14} needs {prefix}scripts/install-mac.conf first (mac_build; see docs/live-reload.md)")
            continue
        probe = run(["sh", "-c", '. "$1" && command -v mac_build >/dev/null', "sh", conf], cwd=root, check=False)
        if probe.returncode != 0:
            failed = True
            print(f"{name:<14} {prefix}scripts/install-mac.conf doesn't define mac_build")
            continue
        if args.dry_run:
            print(f"{name:<14} would write {prefix}scripts/install-mac")
            continue
        open(target, "w").write(template)
        os.chmod(target, 0o755)
        line = f"{name:<14} synced"
        if args.commit:
            try:
                line += "; " + commit_and_push(app, [f"{prefix}scripts/install-mac", f"{prefix}scripts/install-mac.conf"],
                                               "scripts/install-mac is shared-ui's templates/install-mac: a running app "
                                               "is never quit or written, the build is staged for LiveReload")
            except RuntimeError as e:
                git(app, "reset", "-q", "--", rel_conf, check=False)  # the conf stays as it was, unstaged
                revert(app, [rel_target] if existed else [], [] if existed else [rel_target])
                failed = True
                line += f"; not committed, put back: {e}"
        print(line)
    return 1 if failed else 0


def cmd_adopt(args):
    app = os.path.abspath(os.path.expanduser(args.path))
    if not os.path.isdir(os.path.join(app, ".git")):
        sys.exit(f"{app} is not a git checkout")
    if git(app, "status", "--porcelain", "--untracked-files=no"):
        sys.exit(f"{app} has uncommitted changes; commit or stash them first")
    target = latest_tag()
    s = status(app)
    if s["version"]:
        sys.exit(f"{app} already pins SharedUI {s['version']}: use scripts/update-apps")
    done, todo = [], []
    projects = tracked(app, "project.yml")
    manifests = [p for p in tracked(app, "Package.swift") if "dependencies:" in open(os.path.join(app, p)).read()]
    if projects:
        rel = projects[0]
        path = os.path.join(app, rel)
        text = open(path).read()
        entry = (f"  # The shared design system: themes, tokens and components (read its AGENTS.md before writing UI).\n"
                 f"  SharedUI:\n    url: {URL}\n    from: \"{target}\"\n")
        if re.search(r"^packages:\s*$", text, re.M):
            text = re.sub(r"^packages:[ \t]*(?:\n|\Z)", lambda m: m.group(0).rstrip("\n") + "\n" + entry, text, count=1, flags=re.M)
        else:
            text = text.rstrip("\n") + "\npackages:\n" + entry
        open(path, "w").write(text)
        done.append(f"{rel}: SharedUI {target} under packages:")
        todo.append(f"in {rel}, add `- package: SharedUI` to the dependencies of every target that draws UI, then regenerate the project")
    elif manifests:
        todo.append(f'in {manifests[0]}, add .package(url: "{URL}", from: "{target}") and .product(name: "SharedUI", package: "shared-ui") to the UI target')
    else:
        todo.append(f"add the package in Xcode (File > Add Package Dependencies…, {URL}, from {target}) to every target that draws UI")
    os.makedirs(os.path.join(app, "scripts"), exist_ok=True)
    shutil.copy(TEMPLATE, os.path.join(app, "scripts/check"))
    os.chmod(os.path.join(app, "scripts/check"), 0o755)
    conf = os.path.join(app, "scripts/check.conf")
    if not os.path.exists(conf):
        open(conf, "w").write("# This app's own parts of scripts/check (shared-ui's templates/check says what each is).\n"
                              "LINT_PATHS=\"UI/Sources App\"\nTEST_PACKAGES=\"UI\"\n"
                              "build() {\n    echo \"scripts/check.conf: write build()\"; exit 1\n}\n")
    allow = os.path.join(app, "lint/suppressions.allow")
    if not os.path.exists(allow):
        os.makedirs(os.path.dirname(allow), exist_ok=True)
        open(allow, "w").write(ALLOW_HEADER)
    done.append("scripts/check (shared-ui's template), a starting scripts/check.conf and lint/suppressions.allow")
    todo += [
        "in scripts/check.conf, set LINT_PATHS and TEST_PACKAGES and write build() (and web_lint, web_tests, more_tests if it has them)",
        "add the app's theme to shared-ui (looks/standard.json, then scripts/reskin, and an accessor in Sources/SharedUI/Tokens/Themes.swift) from its current colors, and release it",
        "set the default theme once at launch in the app, widget and extensions: SharedTheme.appDefault = .<app>; and .sharedTheme(.<app>) on the root view",
        "add the app to shared-ui's scripts/apps.json so scripts/app-versions and scripts/update-apps see it",
        "then the rest of docs/adopting.md, steps 2 to 7 (theme at the root, the pass-through Theme, lint, then the visual work)",
    ]
    print("Done:\n" + "\n".join(f"  - {d}" for d in done))
    print("Still to do:\n" + "\n".join(f"  {i}. {t}" for i, t in enumerate(todo, 1)))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("status", help="which SharedUI version each app pins")
    p.add_argument("apps", nargs="*")
    p.add_argument("--json", action="store_true", help='{"sharedUiLatest": tag, "apps": {id: version or "none"}}: each version goes to the dashboard as projects/<id>.sharedUi')
    p = sub.add_parser("update", help="move apps to the newest SharedUI tag and run their checks")
    p.add_argument("apps", nargs="*")
    p.add_argument("--to", help="a tag other than the newest")
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--fast", action="store_true", help="run scripts/check --fast instead of the full check")
    p.add_argument("--commit", action="store_true", help="commit and push each app that passes")
    p.add_argument("--timeout", type=int, default=1800, help="seconds one app's check may take")
    p = sub.add_parser("sync-check", help="put templates/check into apps as scripts/check and run it")
    p.add_argument("apps", nargs="*")
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--mode", help="run the new check with this option (--no-build, say) instead of in full")
    p.add_argument("--commit", action="store_true", help="commit and push each app whose new check passes")
    p.add_argument("--timeout", type=int, default=1800, help="seconds one app's check may take")
    p = sub.add_parser("sync-install", help="put templates/install-mac into Mac apps as scripts/install-mac")
    p.add_argument("apps", nargs="*")
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--commit", action="store_true", help="commit and push each app synced")
    p.add_argument("--with-changes", action="store_true",
                   help="sync into a tree with uncommitted changes (yours, made for this move; never someone else's)")
    p = sub.add_parser("adopt", help="put a new app on SharedUI: the package pin and the lint files")
    p.add_argument("path")
    args = parser.parse_args()
    return {"status": cmd_status, "update": cmd_update, "sync-check": cmd_sync_check, "sync-install": cmd_sync_install, "adopt": cmd_adopt}[args.cmd](args)


if __name__ == "__main__":
    sys.exit(main())
