#!/usr/bin/env python3
"""Keeps the apps on SharedUI: which version each is on, moving them to the newest tag, and adopting a new app.

Run through the wrappers: scripts/app-versions, scripts/update-apps, scripts/adopt. Standard library only.
The apps are listed in scripts/apps.json, each a folder beside this checkout (../<dir>).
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
    return [dict(a, path=os.path.join(parent, a["dir"])) for a in listed]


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


def lint_version(app):
    path = os.path.join(app, "lint/shared-ui/VERSION")
    if not os.path.exists(path):
        return None
    m = re.search(r"shared-ui:\s*(\S+)", open(path).read())
    return m.group(1) if m else None


def status(app):
    """What an app is on: the lowest version its manifests ask for, or None when it doesn't use SharedUI."""
    manifests = manifest_pins(app)
    resolved = resolved_pins(app)
    version = min((v for _, _, v in manifests), key=vkey) if manifests else None
    return {"version": version, "manifests": manifests, "resolved": resolved, "lint": lint_version(app)}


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


def sync_lint(app, tag):
    """Runs lint/sync from a checkout of `tag`, so the app's lint copy and VERSION match the version it pins."""
    tmp = tempfile.mkdtemp(prefix="shared-ui-")
    try:
        run(["git", "-C", ROOT, "worktree", "add", "--detach", "-q", tmp, tag])
        run([os.path.join(tmp, "lint/sync"), app])
    finally:
        run(["git", "-C", ROOT, "worktree", "remove", "--force", tmp], check=False)
        shutil.rmtree(tmp, ignore_errors=True)


# Untracked files that mean a chat is mid-change; drafts, build output and agent worktrees don't count.
SOURCE_RE = re.compile(r"\.(swift|ya?ml|resolved|xcconfig|plist|entitlements)$|(^|/)lint/")
SKIP_RE = re.compile(r"(^|/)(\.claude|\.build|build[^/]*|DerivedData)/|\.noindex/")


def new_files(app):
    """Untracked files git doesn't ignore: a chat's work in progress, or leftovers to clean after a failed bump."""
    return set(git(app, "ls-files", "--others", "--exclude-standard").splitlines())


def revert(app, before_new):
    """Puts the app back as it was: tracked files checked out, files the bump created removed (nothing that was there before)."""
    git(app, "checkout", "--", ".", check=False)
    for rel in sorted(new_files(app) - before_new):
        path = os.path.join(app, rel)
        if os.path.isfile(path) or os.path.islink(path):
            os.remove(path)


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
        s = status(a["path"]) if os.path.isdir(a["path"]) else {"version": None, "manifests": [], "resolved": [], "lint": None}
        rows.append((a, s))
    if args.json:
        print(json.dumps({"sharedUiLatest": latest, "apps": {a["id"]: (s["version"] or "none") for a, s in rows}}, indent=2))
        return 0
    print(f"Newest SharedUI: {latest}\n")
    print(f"{'app':<14} {'pins':<8} {'resolved':<9} {'lint':<8} note")
    for a, s in rows:
        resolved = ",".join(sorted({v for _, v in s["resolved"] if v})) or "-"
        notes = []
        versions = {v for _, _, v in s["manifests"]}
        if len(versions) > 1:
            notes.append("pins disagree: " + ", ".join(f"{f} {v}" for f, _, v in s["manifests"]))
        if s["version"] and s["lint"] and s["lint"] != s["version"]:
            notes.append("lint copy differs")
        if not s["version"]:
            notes.append(a.get("note", "not on SharedUI"))
        elif vkey(s["version"]) < vkey(latest):
            notes.append("behind")
        print(f"{a['id']:<14} {s['version'] or 'none':<8} {resolved:<9} {s['lint'] or '-':<8} {'; '.join(notes)}")
    return 0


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
        before_new = new_files(app)
        changed = []
        try:
            changed = write_pins(app, target, revision)
            check = [os.path.join(app, "scripts/check")] + (["--fast"] if args.fast else [])
            result = run(check, cwd=app, check=False, timeout=args.timeout)
            log, ok = (result.stdout or "") + (result.stderr or ""), result.returncode == 0
        except subprocess.TimeoutExpired:
            log, ok = f"scripts/check took over {args.timeout} s", False
        except Exception as e:  # a failed lint sync or an unreadable file: revert this app and go on to the next
            log, ok = f"error: {e}", False
        logfile = os.path.join(tempfile.gettempdir(), f"update-apps-{name}.log")
        open(logfile, "w").write(log)
        if not ok:
            failed = True
            # Put the app back exactly as it was: the tree was clean before, and only pins and lint files changed.
            revert(app, before_new)
            print(f"{name:<14} {before} → {target} FAIL (reverted): {first_error(log)}  [log: {logfile}]")
            continue
        line = f"{name:<14} {before} → {target} pass"
        if args.commit:
            if not git(app, "config", "user.email").endswith("users.noreply.github.com"):
                print(line + "; not committed: the commit email is not a GitHub no-reply address (bump left in the tree)")
                failed = True
                continue
            # Bump only: the version pins and the resolved files, nothing else.
            try:
                git(app, "add", "--", *changed)
                git(app, "commit", "-q", "-m", f"Move to SharedUI {target}, bump only (shared-ui's scripts/update-apps; scripts/check passes)")
            except RuntimeError as e:  # a hook refused it, say: put the app back and go on
                git(app, "reset", "-q", check=False)
                revert(app, before_new)
                failed = True
                print(line + f"; NOT COMMITTED (reverted): {str(e)[:160]}")
                continue
            line += f"; committed {git(app, 'rev-parse', '--short', 'HEAD')}"
            # The tree was clean before the bump: anything else the check left changed is put back, not committed.
            git(app, "checkout", "--", ".", check=False)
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
    sync_lint(app, target)
    done.append("lint/shared-ui (the checker and its rules) and lint/suppressions.allow")
    todo += [
        "add `lint/shared-ui/shared-ui-lint <source folders>` to the app's scripts/check, and `lint/shared-ui` to .swiftlint.yml's excluded",
        "add the app's theme to shared-ui (Sources/SharedUI/Tokens/Themes.swift) from its current colors, and release it",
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
    p = sub.add_parser("adopt", help="put a new app on SharedUI: the package pin and the lint files")
    p.add_argument("path")
    args = parser.parse_args()
    return {"status": cmd_status, "update": cmd_update, "adopt": cmd_adopt}[args.cmd](args)


if __name__ == "__main__":
    sys.exit(main())
