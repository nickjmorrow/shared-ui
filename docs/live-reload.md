# Installing a Mac app, and LiveReload

Everything a Mac app needs to install its builds the one safe way. The rule behind it: a running app is never quit,
and its bundle is never written, moved or removed from outside. The app swaps a new build in by itself.

## The pieces

| Piece | Where | What it does |
|---|---|---|
| `install-mac-app` | shared-ui `scripts/` | Installs one built `.app`: staged beside a running copy, or installed at once |
| `scripts/install-mac` | each Mac app, a copy of `templates/install-mac` | Builds the app (its `scripts/install-mac.conf`), then runs `install-mac-app` from the SharedUI revision the app pins |
| `LiveReload.start()` | SharedUI, the app's `init()` | Loads a staged build by itself when nothing holds it |

## install-mac-app

`install-mac-app <built.app> [<dest.app>]` (dest defaults to `/Applications/<Name>.app`):

- **Running** means any process with a file of `<dest.app>` open, its executable included: the app, a helper or an
  extension. It's found by the file itself (`lsof`), so a copy opened through a symlink, by a relative path or in other
  letter case still counts. Another user's process with the same executable name counts too, since this user can't
  see its files. When in doubt it stages.
- **With the app running**, the build is copied into a private `.part` folder beside it, then renamed to
  `.<Name>.app.staged`. An older staged build goes aside by a rename first. The running bundle isn't touched, and
  nothing is quit. If staging fails (a full disk, a folder it can't write), the script stops with an error, the
  installed app is as it was, and the `.part` folder is removed.
- **With none running**, the build is copied to `.<Name>.app.new`, then swapped in by two renames. If the second
  rename fails, the old copy goes back. The script looks again right before the swap, so an app opened during the
  copy gets the build staged instead.
- **It refuses** a destination that holds another app (a different bundle id), a build with no executable, and a
  literal `~` in the destination.
- **The one window left:** an app opened in the instant between the last look and the first rename is moved aside
  with its files whole. It keeps running from `.<Name>.app.old`, and the script says so and leaves that folder.
- **It tells you** when the running copy has no LiveReload: the staged build then waits until the app isn't running
  and the script runs again. It never quits the app to get there.
- `LIVE_RELOAD_STAGE=1` always stages.

Tested in `Tests/SharedUITests/LiveReloadTests.swift`, with a real process running from a test bundle in a temporary
folder (a copy of `/bin/sleep`: no window, no Dock icon), never one of his apps:

- the running copy keeps running and not one file of its bundle changes;
- a copy opened through a symlinked folder, installed to under other letter case, is still seen (this test fails
  with the file check taken out);
- a staging that fails leaves the installed app alone;
- another app at the destination is refused.

## scripts/install-mac (the template)

Every Mac app installs with `scripts/install-mac [Release|Debug]`. It is shared-ui's `templates/install-mac`, put
there by `scripts/sync-install <app> --commit` from shared-ui. Don't edit it in the app. What is the app's own goes in
`scripts/install-mac.conf`:

```sh
# scripts/install-mac.conf: Forge's
mac_build() {
    (cd App && ../scripts/generate-project.sh --quiet)
    xcodebuild -project App/Forge.xcodeproj -scheme Forge -configuration "$1" -destination 'platform=macOS' \
        -derivedDataPath App/build.noindex build -quiet
    BUILT="App/build.noindex/Build/Products/$1/Forge.app"
}
# DEST="$HOME/Applications/Forge.app"   # only if it isn't /Applications/<Name>.app (Grimoire's is ~/Applications)
```

`install-mac` fetches `install-mac-app` the way `scripts/check` fetches its lint (the same code, so an app whose check isn't synced yet works too): the SharedUI checkout at the revision
the app pins, the same one its lint uses. It refuses to install with an `install-mac-app` older than 0.10.0's.

An app's other scripts (`build-mac.sh`, `reload-mac.sh`) either call `scripts/install-mac` or only build. None copies
into `/Applications` itself.

## LiveReload in the app

1. In the `App`'s `init()`, right after `SharedTheme.appDefault`: `LiveReload.start()`.
2. A view with work he'd lose (unsaved edits, a draft): `.holdsLiveReload(hasUnsavedEdits)`.
3. Keep the selected screen and the open item in `@AppStorage`, so they come back after a reload.
4. The app has no App Sandbox and can write to its install folder.

The reload waits until nothing holds it, no sheet is open, and he isn't using the app (it's in the background, or
two minutes idle). It quits normally, moves the staged build in, and a watcher reopens it, with `open -g` if it was
in the background. A build that doesn't come up healthy in eight seconds is replaced by the previous one.
How it works in detail, and what the probe checks: adopting.md, "Moving from 0.7.9 to 0.8.0".

- Mac Catalyst apps (Stacks) can't use LiveReload: it is AppKit only. They still install through `install-mac`, which
  stages while the app runs. The build goes in the next time it runs with the app closed.
- Hecate and Cauldron have their own reload (`AppUpdate`), which reads the same `.staged` name, so `install-mac`
  works for them as it is.
- iPhone, iPad and Watch apps need none of this: installing there replaces the app.

## What an agent must never do

- `cp`, `ditto`, `rsync`, `mv` or `rm` into or out of an installed app's bundle in `/Applications` or `~/Applications`.
- `pkill`, `killall`, `kill`, or `osascript -e 'quit app …'` on his apps, to install or for any other reason.
- `open` an app in front: tests use `open -g` on a copy of their own.

If an app's README, CLAUDE.md or docs say otherwise, the doc is wrong: install with `scripts/install-mac`.
