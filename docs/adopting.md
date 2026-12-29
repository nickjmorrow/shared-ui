# Moving an app onto SharedUI

The recipe an agent follows to move one app over. Steps 1 to 5 change nothing on screen and land together; steps 6 and 7 change how things look or read, so they go one screen at a time with a before and after screenshot.

Read [AGENTS.md](../AGENTS.md) first. Run the app's `scripts/check` after every step.

## The themes

| App | Theme | Appearances | The app's own colors (`extras`) |
| --- | --- | --- | --- |
| Forge | `.forge` | dark | plate: `plateInk`, `ember`, `bone`, `brass` |
| Coinbox | `.coinbox` | dark | plate: `plateInk`, `brass`, `bone`, `ember`, `plateMuted` |
| Ledger | `.ledger` | dark | plate: `plateInk`, `brass`, `bone`, `sage`, `plateMuted` |
| Grimoire | `.grimoire` | dark, light | `tag`, `code`, `codeBackground` |
| Practice | `.practice` | dark, light | `coral`, `moss`, `sand`, `dusk` |
| Almanac | `.almanac` (tarot black in dark, ivory paper in light; light cards are outlined) | dark, light | `accentFill`; plate: `plateInk`, `brass`, `bone`, `plateMuted` |
| Omen | `.omen` | dark | `aqua`, `gold`, `orchid`, `plateInk`, `brass`, `bone`, `plateMuted`, `ember`, `moonsilver`, `verdigris` |
| Sprig | `.sprig` (system look) | dark, light | |
| Tend | `.tend` (system look) | dark, light | |
| Haunt | `.haunt` (system look) | dark, light | `sun`, `teal`, `sky` |
| Lore | `.lore` (system look) | dark, light | |
| Lantern | `.lantern` (outlined cards in both) | dark, light | |
| Cauldron | `.cauldron` | dark | |
| Stacks | `.stacks` (Night in dark, Paper in light) | dark, light | `highlightYellow`, `highlightBlue`, `highlightGreen`, `highlightPink`, `highlightPurple`, `marigold` |
| Daily | `.daily` (Midnight Sun's grounds and roles) | dark, light | air plate: `plateInk` (bronze), `brass`, `bone`, `ember`, `plateMuted`, `lavender` |

`.midnightSun` is the default and Stacks' third reader theme. Each theme's doc comment in `Sources/SharedUI/Tokens/Themes.swift` says which role holds which of the app's old names and which values are new.

## System-look apps (Sprig, Tend, Haunt, Lore)

`SharedTheme.system(name:dark:light:)` makes a theme for an app that keeps the platform's look. The app gives its accent for each appearance (`Accent(RGB(0x1F6F62), on: RGB(0xFFFFFF))`); `.sprig`, `.tend` and `.haunt` were built this way; their values are now in `looks/standard.json` like every theme's.

- The grounds (`background`, `bar`, `card`, `field`, `raised`), `line` and the text roles (`text`, `dim`, `faint`) draw the platform's semantic colors: on iOS `systemBackground`, `secondarySystemBackground`, the system fills, `separator`, and the primary, secondary and tertiary labels; on the Mac `textBackgroundColor`, `windowBackgroundColor`, `controlBackgroundColor`, `separatorColor` and the label colors. They follow light and dark, Increase Contrast and each platform's own grays, exactly as `Color.primary` and `Color(.secondarySystemBackground)` did in the app.
- The accent, `onAccent` and the status roles (`done`, `danger`, `warning`, `info`, `record`) are fixed values, because system green or yellow is not readable as text on a light ground. They do not change under Increase Contrast, so the contrast tests hold them to 4.5:1 against the system's standard grounds.
- The theme's swatch holds a close fixed value for each platform role. Tests use it, and so does code that needs a number (`swatch(for:)[.card].platformColor`); what is drawn is the system's color.
- The system's secondary label is about 3.4:1 on white at standard contrast. That is the system look these apps chose; a reader who needs more turns on Increase Contrast and gets it.
- Leave `List` and `Form` alone: `.listSurface()` changes nothing under a system theme, and rows need no `.listRowBackground`. On the Mac a card and the window's content ground are the same color, as they are in AppKit.
- `.sharedTheme(.sprig)` still sets the tint, so remove the app's own `.tint(…)`.

## 1. Add the dependency

`scripts/adopt ../<app>` (from this checkout) does the mechanical part: it adds the newest tag to the app's
`project.yml` `packages:` (or says the line to add to its `Package.swift`), puts in `scripts/check` (the shared
template) with a starting `scripts/check.conf`, and prints what is left: the target dependencies, the check's
settings, the theme, `SharedTheme.appDefault`,
and an entry in `scripts/apps.json`. It refuses an app with uncommitted changes or one already on SharedUI. By hand:

In the app's UI package:

```swift
dependencies: [.package(url: "https://github.com/nickjmorrow/shared-ui", from: "0.5.3")],
targets: [
    .target(name: "AppUI", dependencies: [.product(name: "SharedUI", package: "shared-ui")]),
]
```

An XcodeGen app with no UI package adds it in `project.yml`:

```yaml
packages:
  SharedUI: { url: https://github.com/nickjmorrow/shared-ui, from: 0.5.3 }
targets:
  App:
    dependencies:
      - package: SharedUI
```

Commit the updated `Package.resolved`.

A widget, Watch or share target that draws with SharedUI declares the package itself (in `project.yml`), at the same version as the app's UI package. Xcode resolves one version for the whole project, so two different `from:` values only hide which one you are getting: bump them together.

## 2. Set the theme at the root

On the window's root view, and on each sheet's root on macOS:

```swift
import SharedUI

WindowGroup { RootView().sharedTheme(.practice) }
```

`.sharedTheme` sets the tint and the screen ground, and forces dark mode for a dark-only theme. Remove the app's own `.preferredColorScheme`, `.tint` and root background where they did the same job. Stacks pins an appearance per screen instead: `.environment(\.colorScheme, .dark)` on the library, the reader's choice in the reader.

## 3. Turn the app's `Theme` into a pass-through

Keep the app's `Theme` (or `Palette`, `Ink`) names and replace every value with the shared one. Every screen then draws from SharedUI in one change, and no call site moves:

```swift
import SharedUI
import SwiftUI

public enum Theme {
    private static let shared = SharedTheme.practice

    public static let night0 = shared.color(.background)
    public static let night1 = shared.color(.bar)
    public static let night2 = shared.color(.card)
    public static let night3 = shared.color(.field)
    public static let rule = shared.color(.line)
    public static let ink = shared.color(.text)
    public static let inkDim = shared.color(.dim)
    public static let inkFaint = shared.color(.faint)
    public static let sun = shared.color(.accent)
    public static let sunInk = shared.color(.onAccent)
    public static let sky = shared.color(.done)
    public static let horizon = shared.color(.danger)
    public static let coral = shared.color(extra: "coral")
}
```

`color(_:)` returns a plain `Color` that follows light and dark, so code that needs a `Color` (gradients, `listRowBackground`, a `Color` parameter) keeps compiling. Then delete what the old file no longer needs: the `Color(hex:)`, `init(light:dark:)` and `dyn` helpers and the `UIColor`/`NSColor` extensions.

Where the old code set a color through opacity (`text.opacity(0.62)`), use the role that replaced it (`.dim`).

AppKit and UIKit code that can't take a SwiftUI color (attributed text, a text view) reads the number: `SharedTheme.grimoire.swatch(for: scheme)[.text].platformColor`, or `SharedTheme.omen.extra("aqua", for: scheme)` for a ramp.

Check: build, open each main screen, and compare with a screenshot from before. Nothing should have moved. The few values that differ from an app's originals are listed at the end of this page; those are the only differences to expect.

A widget target links SharedUI too. `.sharedTheme` would paint the screen ground over the plate, so a widget's root sets the theme alone, and draws from the theme's plate extras:

```swift
PlateView()
    .themeOnly(.forge)
    .containerBackground(SharedTheme.forge.color(extra: "plateInk"), for: .widget)
```

Inside, `ThemeExtra("brass")`, `ThemeExtra("bone")` and the rest are used like roles (the names are in the table above). A plate laid out on a fixed design grid and scaled as a whole sets its type with `Font.drawing(size:weight:design:)`, and its edges with `Radius.widget` and `Radius.widgetInset`. The same `.themeOnly` goes on any view the root's environment doesn't reach (a toolbar item, a popover, a Live Activity); without it `ThemeColor` draws the default theme.

An app whose theme is data (a file the user edits) builds a `SharedTheme` from it at run time: `RGB(hex:)` for each value, `Swatch(…)`, `SharedTheme(name:dark:light:extras:)`, then `.sharedTheme(theme)` at the root, set again when the file changes. Run `theme.contrastProblems()` first; if it isn't empty, show the lines or fall back to the built-in theme.

## 4. Turn on the lint rules for the whole app

Every app's `scripts/check` is this repo's `templates/check`, put in by `scripts/sync-check` (or `scripts/adopt`).
Never edit it in the app: `scripts/app-versions` shows an edited one as "own". It runs, in order:

1. the app's own non-Swift lint (`web_lint`), then SwiftFormat and SwiftLint `--strict` (a warning fails);
2. SharedUI's lint rules on `LINT_PATHS`, from the package itself at the revision the app resolves (its
   `Package.resolved`, else the version its manifest pins), fetched once into `~/Library/Caches/shared-ui`. No copy
   of the rules lives in the app, so none can drift or be edited;
3. `--fast` stops here; then the app's non-Swift tests (`web_tests`), `swift test` for each of `TEST_PACKAGES`, and
   `more_tests`;
4. `--no-build` and `--swift` stop here; then `build()`, which builds the app. `build_app <project> "<scheme>
   <destination>"…` builds each unsigned into the app's own DerivedData folder.

What is the app's own goes in `scripts/check.conf`, for example Forge's:

```sh
LINT_PATHS="UI/Sources App/iOS App/Mac App/Shared App/Widgets App/Watch"
TEST_PACKAGES="Core UI CLI"
more_tests() {
    step "MCP server tests (against the release CLI)"
    swift build --package-path CLI -c release
    python3 -m unittest discover -s mcp
}
build() {
    scripts/generate-project.sh --quiet
    build_app App/Forge.xcodeproj "Forge platform=macOS" "ForgeiOS generic/platform=iOS Simulator"
}
```

`LINT_PATHS` are the folders the rules cover; test code is skipped. Give the whole app. If that is more findings than
one change can fix, give the folders already clean and widen the list as screens are fixed.

Forge, Coinbox and Ledger copied an older set of rules into `.swiftlint.yml` under `custom_rules`, scoped with `included:`. Delete that block there; SharedUI's lint replaces it.

## 5. Suppressions

The same command fails on any `swiftlint:disable` or `swiftformat:disable` in non-test app code that isn't listed in `lint/suppressions.allow`, and on any listed line that is no longer in the code. For each one the app already has, fix the code if you can. If the check is wrong there, list it:

```
apple/UI/Sources/PracticeUI/NoteText.swift | swiftlint:disable:next force_try | a constant pattern cannot fail
```

The format is `file | directive | reason`, with the file relative to the app's root. A reason is required. One line covers every identical directive in that file.

A file the SharedUI rules can't apply to at all (Practice's `TextZoom.swift`, which wraps the font API) is left out of them from the same list, with no comment in the code:

```
apple/UI/Sources/PracticeUI/TextZoom.swift | exclude | wraps Font so the Mac's text zoom applies; the sizes are the system's
```

Prefer this to an inline `swiftlint:disable shared_ui_…`: the app's own SwiftLint run doesn't know those rule names and reports the comment as `superfluous_disable_command` (and a file-wide one as `blanket_disable_command`). `lint/sync` lists the files that still have such comments. If one must stay for a single line, add both of those rule names to `disabled_rules` in the app's `.swiftlint.yml`.

## 6. Replace what the rules flag

Each lint message names the replacement. In short:

| Flagged | Use |
| --- | --- |
| `Color(red:…)`, `Color(hex:…)`, `#colorLiteral` | `ThemeColor.<role>`, or `ThemeExtra("name")` for one of the app's own colors |
| `.font(.system(size: 13))` | `.textRole(.secondary)` or a text style; `.titleFace(.title3)` for the theme's title face; `.custom(name, size:, relativeTo:)` for another font |
| `Color.black.opacity(0.35)` behind a drawer, a black shadow | `ThemeOverlay.scrim`, `ThemeOverlay.shadowColor` |
| A stored hex color | `RGB(hex: text)?.color` |
| `cornerRadius: 12` | `Radius.card` (or `.xxs` 2, `.xs` 4, `.small` 6, `.control` 10), with `style: .continuous` |
| `.foregroundColor(x)` | `.foregroundStyle(x)` |
| `.cornerRadius(x)` | `.clipShape(.rect(cornerRadius: Radius.card, style: .continuous))` |
| `NavigationView` | `NavigationStack` or `NavigationSplitView` |
| `.tabItem { … }` | `Tab("Title", systemImage: "…") { … }` |
| `.onChange(of: x) { value in … }` | `{ old, new in … }` or `{ … }` |
| `Task.sleep(nanoseconds:)` | `Task.sleep(for: .seconds(1))` |

Fixed font sizes are the step that changes how a screen reads, because text starts following the reader's text size. Pick the text role by the job the text does (AGENTS.md lists them), not by the nearest size. Do one screen per commit, check it at the default size and at the largest accessibility size, and show a before and after.

In new and touched code, write `ThemeColor.text` instead of `Theme.ink`. When no call site uses the app's `Theme` any more, delete it.

## 7. Swap in the shared components

Per screen, using the table in AGENTS.md: `Card` or `.cardSurface()`, `Chip`, `SectionLabel`, `EmptyState`, `.buttonStyle(.primary / .secondary / .pressable)`, `.listSurface()`, `.screenSurface()`, `DisplayFormat`, `.animate` and `.enters`. Views that belong to one app (status glyphs, money, calendar cells) stay in the app, built from tokens.

## Done means

- `scripts/check` is the shared template, its `LINT_PATHS` cover every folder of app UI code, and it passes.
- The app has no color values, fixed font sizes or literal radii of its own.
- `lint/suppressions.allow` holds only entries with a real reason.
- The app's `CLAUDE.md` tells agents to read SharedUI's AGENTS.md before writing UI.

## Keeping apps current

Three scripts, run from this checkout; the apps are the folders beside it listed in `scripts/apps.json`.

| Command | What it does |
|---|---|
| `scripts/app-versions [app…]` | One row per app: the version its manifests pin (the lowest, if they disagree), its `Package.resolved`, whether its `scripts/check` is the shared template (`template`, `old template` or `own`), and whether it is behind. `--json` prints `{"sharedUiLatest": tag, "apps": {id: version or "none"}}`, read from the real pins, never typed by hand: each app's version goes to the dashboard as `projects/<id>.sharedUi` |
| `scripts/update-apps [app…]` | Moves each app to the newest tag (`--to` for another) in every place it pins one (`Package.swift`, `project.yml`, `Package.resolved`), then runs the app's own `scripts/check` (`--fast` for format and lint only). One line per app: before → after, pass or FAIL with the first error and the log's path. A failing app is put back exactly as it was. `--commit` makes one bump-only commit per passing app (the pins and resolved files, nothing else; only with a GitHub no-reply commit email) and pushes it, except in a repo with no `origin`, which is committed only. `--dry-run` lists what it would change |
| `scripts/sync-check [app…]` | Puts `templates/check` into each app as `scripts/check` (the app's own steps stay in `scripts/check.conf`, which must exist), takes out an old `lint/shared-ui` copy, and runs the new check (`--mode --no-build` to skip the build). An app that fails is put back as it was. `--commit` commits and pushes each that passes (only commits, in a repo with no `origin`) |
| `scripts/sync-install [app…]` | Puts `templates/install-mac` into each Mac app (`"mac": true` in apps.json) as `scripts/install-mac`. The app's `scripts/install-mac.conf` must exist and define `mac_build`. It installs nothing. `--commit` commits the two files. See [live-reload.md](live-reload.md) |
| `scripts/adopt <app folder>` | A new app's first step (see 1 below) |
| `scripts/deploy-apps [app…]` | Builds the apps' iPhone and Mac versions side by side (`-j`, 4 at once; one job per app at a time, each with its own derived-data folder from `ios` in apps.json) and installs them: iPhone through `xcrun devicectl`, one install at a time, retried three times 20 s apart while the phone is locked; Mac only through the app's `scripts/install-mac`, so a running app is never quit or overwritten (it is staged for live reload). `--phone` / `--mac` for one side, `--device NAME`, `--dry-run` for the plan. One line per job (built, installed, staged, FAILED with the log's path) and the wall-clock time against the jobs' sum; logs in `~/Library/Logs/shared-ui/deploy-apps/<time>/`. It skips busy apps like `update-apps`; name the apps when a chat is building one. It never opens an app or takes focus |

`update-apps` never touches app code, and skips an app that is busy: uncommitted changes, another branch, or
commits not yet pushed or pulled. A chat mid-build shows up that way; one between commits does not, so leave out
apps whose chats are building (name the others). An app whose `scripts/apps.json` entry has `"hold": "<why>"` is always skipped; remove the field when
the hold ends. Installing on devices is each app's chat's, or `deploy-apps` when he asks for every app at once.

### Season icons (iPhone)

An app that follows the season icons switches its iPhone icon to the look chosen once for every app (standard, winter, any later look) with no reinstall. iOS lets an app change its icon only while it is open and shows its own short alert each time, so each app switches the next time it is opened. The Mac is not covered: its icons switch outside the apps, through the look file (dotfiles' `mac/apply-icons.sh`). Nothing here recolours screens: winter is for icons and widgets only.

Once per app (needs SharedUI 0.15.2 or later):

1. In dotfiles' `themes/midnight-sun`, `./plates.py alternates <app>` writes `AppIcon-<look>.appiconset` beside the app's iPhone `AppIcon` set, one per look. Commit them in the app.
2. On the iOS target in `project.yml`: `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS: YES`, and the `group.com.nicholai.looks` app group in its entitlements (`LookIcons.sharedGroup`).
3. `.followsLookIcons(appGroup: "<the app's own group>")` once on the root view (leave `appGroup` out for an app with no widgets); `SeasonIconsRow(appGroup: …)` in its settings. With a group, the choice is copied there too so the app's widgets follow it.
4. Build and install it once (`scripts/deploy-apps <app>`).

Pick standard by name, never by going back to the app's primary icon: some apps' primary `AppIcon` is already the winter one.

**A new look:** add its look file here (`scripts/reskin`), run `./plates.py alternates` (every app at once), commit each app's new sets, then `scripts/deploy-apps` once. From then on, switching to it is the settings row.

**The release routine:** push the release commit and wait for its GitHub CI run to pass (`gh run watch <id> --exit-status`). Never tag before that run is green: a Mac's newer Xcode can build what GitHub's runner can't (0.7.0 to 0.7.3 shipped red that way). Then tag and push; `scripts/update-apps --commit` for the apps the release is for and any idle
app that is behind; `scripts/app-versions --json`, written to the dashboard (the shared-ui chat writes it with the
dashboard's database tool: a script can't reach it); then message every app chat still behind directly, one line
each: the version and whether it is must-take or can-skip for that app. Spot-check results go straight to the app's
chat too. Bundle changes into one tag about every 30 minutes rather than many small ones: each tag makes the apps
bump again.

### Which releases an app must take

Every 0.5.x release so far is additive: nothing an app calls was removed or renamed. A release is **must take**
for the app it was made for (its theme or a piece it asked for) and for any app it fixes; **may skip** for the rest,
which lose nothing by waiting. Because `update-apps` jumps straight to the newest tag, skipping costs nothing:
five releases in an hour are one bump, whenever the app next needs one. Every release section ends with a table
saying which apps must take it ("bump") and which need nothing.

| Release | Must take | May skip |
|---|---|---|
| 0.5.8 | every app with soft chips or soft `FilterChip`s (labels now read in light) | — |
| 0.5.9, 0.5.10 | Forge | all others |
| 0.5.11 | Almanac | all others (the font ships in every app either way) |
| 0.5.12 | Sprig | all others |
| 0.5.13, 0.5.15, 0.5.16 | Grimoire | all others |
| 0.5.14 | Ledger | all others |
| 0.5.17 | Cauldron, Haunt, Coinbox | all others |
| 0.5.18 | Tend, Practice | all others |
| 0.5.19 | Practice, and any app with a button inside an edged card | all others |
| 0.5.20 | Grimoire | all others |
| 0.6.0 | every app (the component overhaul: swap hand-built rows, fields, banners and sheet chrome) | none |
| 0.6.1 | Hecate (its theme); every app on 0.6.0 (roomier chips, 44 pt sheet and stepper buttons) | none |
| 0.6.2 | Ledger (ListRow options); every app taking the overhaul | none |
| 0.6.3 | Forge, Sprig, Tend, Ledger (the gaps they found); every app taking the overhaul | none |
| 0.6.4 | Skip it: its new squeeze test failed on iOS | none |
| 0.6.5 | Any app taking 0.6.3 or 0.6.4: take 0.6.5 instead | none |
| 0.6.6 | Hecate (its cards' edge); others can skip | none |
| 0.6.7 | Any app on the Mac with a themed toggle, outlined chip, segmented pill or capsule button; others can skip | none |
| 0.6.8 | Any app taking the overhaul (no button today draws the fixed outline); others can skip | none |
| 0.6.9 | Apps with `.rowsInList()` forms or a `Notice`; take it on your next bump | none |
| 0.6.10 | Apps with a `Notice` that has an action; take it on your next bump | none |
| 0.7.4 | Every app on 0.7.0 to 0.7.3: those don't build on GitHub's CI | none |
| 0.7.5 | Tend, Sprig, Almanac, Cauldron, Practice (their gaps); any app with a themed `DisclosureGroup` or `CollapsibleSectionLabel` gets the new chevron | all others |
| 0.7.6 | Cauldron (and any app on `.checkBoxStyle(.done)`) | all others |
| 0.7.7 | Cauldron (to draw design B's ring and tick) | all others |
| 0.7.8 | Hecate (look A's colors on the Mac) | all others |
| 0.7.9 | Cauldron, Coinbox, Forge, Practice, Sprig, and any app with a `CheckBox`, `CheckRow` or `CheckCircle` (clearer unticked outlines) | all others |
| 0.8.0 | Every Mac app, to load new builds by itself (`LiveReload`); Forge first | iPhone- and Watch-only apps |
| 0.8.1 | Daily (its theme, `.daily`) | all others |
| 0.9.0 | Forge, Ledger, Stacks (to drop their own loggers for `AppLog`); every app for the shared check (`scripts/check` from `templates/check`) | none: every app moves to it, in a bump-only commit; the shared check goes in apart, with `scripts/sync-check` |
| 0.10.0 | Every Mac app: `scripts/install-mac` from `templates/install-mac`, and the hardened `install-mac-app` it runs from the pin | iPhone-, Watch- and web-only apps |
| 0.11.0 | Every app with a home-screen widget (`WidgetFrame`): Ledger, Almanac, Practice, Haunt, Sprig, Stacks, Daily; Forge for its first one; Omen and Tarot once they depend on it | apps with no home-screen widget |
| 0.12.0 | Every app with a home-screen widget: the app icon leaves every widget (`WidgetFrame` ignores `icon:`; drop it, and let content that sat beside the mark's column take the full width); apps that want to follow a look (`SharedLook`); apps with `RGB(0x…)` or `RGB(hex: "#…")` in their code (today Hecate 151, Chroma 6, Grimoire 2) fix or list them when they bump, for the new `shared_ui_rgb_literal` rule | the rest: nothing changes on screen until an app sets a look |
| 0.13.0 | Hecate (its own palette, dark only; it moves off the `a…` extras before 0.14.0 removes them) | every other app: nothing changes on screen. Optional: `ThemeExtra.soft(_:)` and `SoftTint.edge` for any app with a tinted extra |
| 0.14.0 | Hecate, once it reads no `ThemeExtra("a…")` (true from its 901f748) | every other app: nothing changes |
| 0.14.1 | Any app with a `FilterChip` in a wrapping bar (Sprig first): chips no longer change width when selected | apps without `FilterChip`: nothing changes |
| 0.14.2 | Lore (its theme, `.lore`, in place of the one it builds itself) | all others: nothing changes |
| 0.15.0 | Forge (its winter screens: slate grounds, an ice-blue glow, cold glass) | all others: nothing changes; the standard look is the same value for value |
| 0.15.1 | Lantern (its own theme, `.lantern`, in place of `.midnightSun`); Forge, if it took 0.15.0: winter no longer has screen colours for it | all others: nothing changes |
| 0.15.2 | Every app with an iPhone plate icon, to switch its icon with the chosen look: `LookIcons`, `.followsLookIcons(appGroup:)` and `SeasonIconsRow` (see [Season icons](#season-icons-iphone)) | nothing changes on any screen; apps that don't adopt just bump |

## Values that differ from the apps' originals

Changed so the theme passes the contrast tests (body text 7:1, secondary text and accent 4.5:1, decoration 3:1):

| Theme | Role | App's value | Theme's value | Why |
| --- | --- | --- | --- | --- |
| Sprig light | record (star) | `#B07A00` | `#916600` | 4.5:1 on a card; the app only needed 3:1 for an outline |
| Sprig light | done | system green `#248A3D` | `#207E39` | 4.5:1 on a card |
| Tend dark | accent | moss `#2E6B4A` in both appearances | `#7CC29B` | the app's moss is 2.7:1 on a dark card |
| Haunt dark | accent | indigo `#5C5EDB` in both appearances | `#8E90F5` | the app's indigo is 3.3:1 on a dark card |
| Haunt light | accent | `#5C5EDB` | `#5759D6` | 4.5:1 on a field (the app's is 4.4:1) |
| Haunt light | sun, teal, sky | `#EDBD38`, `#33A89E`, `#4F94DB` | `#8A6400`, `#1F7A72`, `#2F6FB0` | 3:1 on a light card; dark keeps the app's values |
| Stacks Night | dim | `#8C7655` | `#927F5E` | 4.5:1 on a field |
| Stacks Night | faint | `#5E4E38` | `#6D5E4C` | 3:1 on a card |
| Stacks Paper | dim | `#6F6A60` | `#656056` | 4.5:1 on a field |
| Stacks Paper | faint | `#9A9385` | `#8B8478` | 3:1 on a card |
| Stacks Paper | accent | `#B8860B` | `#7C5C0B` | 4.5:1 as text on a card and under white text; this one is visible |
| Almanac | dim | text at 62% opacity | `#9A9790` | the same blend on the ink ground, as a solid |

Sprig's grounds, lines and labels are the system's own colors again (0.4.0 had them as fixed values); only its accent, star and status colors are fixed.

New, because the app had no value for the role (so nothing on screen changes until a screen uses it):

- Almanac: bar, field, raised, faint, accentBright, done, danger, warning, info.
- Omen: bar, card, field, raised, faint, accentBright, danger, info.
- Cauldron: bar, field, faint, accentBright, done, warning, info.
- Stacks: bar and field in Night, accentBright, done, warning, info in both.
- Practice: accentBright; raised is the field value.
- Sprig, Tend, Haunt: accentBright, onAccent and the status colors (the system's green, red, orange and blue, darkened in light to read as text).
- Grimoire: none; it is Midnight Sun with Grimoire's panel, border and warning values.

## Moving from 0.4.0 to 0.5.0

0.5.0 only adds; nothing an app wrote against 0.4.0 changes meaning. Two things look different without a code change: a disabled `.primary` or `.secondary` button now draws disabled (remove any hand-made dimming), and `.sprig` draws the system's own grounds and labels instead of fixed copies of them. Bump `from:` to `0.5.0`, update `Package.resolved`, run `lint/sync` again (the checker changed, so the old copy's hash no longer matches a new one), then drop the app's workarounds:

| App | Workaround in the app | Replace with |
| --- | --- | --- |
| Forge | the Live Activity's own `Color(red:…)` plate values (accent, ink, bone, brass) | `.themeOnly(.forge)` on the widget root and `ThemeExtra("plateInk" / "ember" / "bone" / "brass")` |
| Forge | the remaining `.font(…)` calls | `.callout`, `.titleSmall`, `.fine` and the figure roles at footnote, subheadline and callout size |
| Ledger | `LabelChip` | `Chip(label.name, color: RGB(hex: label.color)?.color ?? …)` |
| Ledger | `headingFont(_:)` | `.textRole(.titleSmall)`, or `.titleFace(.body)` / `.titleFace(.subheadline)` at the other sizes |
| Ledger | `Color.ledger(_:)`, `Color.stored(_:)` | `SharedTheme.ledger.color(_:)` (it was already this), `RGB(hex:)?.color` |
| Ledger | the widget's plate colors, fixed sizes and radii, and its allow-list line | the `.ledger` plate extras, `Font.drawing(size:)`, `Radius.widget` / `.widgetInset` |
| Ledger, Grimoire | `Color.black.opacity(…)` scrims and shadows | `ThemeOverlay.scrim`, `ThemeOverlay.shadowColor` |
| Coinbox | `AmountPill` | `Chip(text, tone:, filled: true, size: .large)`; a fill that isn't a tone stays in the app |
| Coinbox | the keypad's own amount size | `.textRole(.figureHero)` |
| Coinbox | the widget's `Color(red:…)` values and its allow-list line | the `.coinbox` plate extras (the widget's ember, mint, rose and dim are `brass`, `bone`, `ember`, `plateMuted`); link SharedUI in the widget target |
| Almanac | `Color.stored(_:)` | `RGB(hex:)?.color ?? SharedTheme.almanac.color(.dim)` |
| Almanac | `GridRadius` | `Radius.xs` (4), `Radius.xxs` (2); 3 and 1.5 round to these |
| Almanac | `Font.baskerville(_:bold:relativeTo:)` | the title roles draw Baskerville on their own; elsewhere `.titleFace(.footnote, bold: false)`. Sizes become the text style's (title2 is 22, not 24) |
| Almanac | `gridLimit`, `barLimit` | keep `.dynamicTypeSize(...DynamicTypeSize.xLarge)`; no shared helper (see below) |
| Almanac | `Plate.swift`'s colors, fonts and radii, and its allow-list line | the `.almanac` plate extras, `Font.drawing(size:design:)`, `Radius.widgetInset` |
| Practice | `SharedLook.swift` (`Tag`, `ZoomedTextRole`, `mainAction()`) | `.sharedTextScale(TextZoom.shared.scale)` at the root: `Chip`, `.textRole` and the button styles follow it; `.controlSize(.small)` for the Mac-sized button |
| Practice | `Corner` | `Radius.xs`, `Radius.xxs` |
| Practice | passing a file list to leave out `TextZoom.swift` | `… TextZoom.swift \| exclude \| reason` in `lint/suppressions.allow`, and give the whole folder |
| Practice | its own weekday date formats | `DisplayFormat.day(date, weekday: true)` where the short form fits; the long form ("Friday, November 5") stays in the app |
| Omen | `GlyphTint` | `RGB.color` is public: pass the color |
| Omen | `.environment(\.sharedTheme, .omen)` on the widget | `.themeOnly(.omen)` (also sets the tint) |
| Omen | `widgetCorner`, `frameCorner` | `Radius.widget`, `Radius.widgetInset` |
| Omen | `Font.omen(_:)`, `eyebrow` and their two allow-list lines | `Font.drawing(size:weight:design:)` |
| Grimoire | `AppText` | `.sharedTextDensity(.compact)` on the chrome, then text roles by job: meta is `.secondary` (11 pt), note `.callout` (12), row `.body` (13), heading `.title` (17 semibold); the flashcard's 22 pt question is `.titleFace(.title)` |
| Grimoire | accent with alpha for selection | `ThemeOverlay.selection` |
| Grimoire | extras that needed alpha at the call site | `Extra(dark:, opacity:)` |
| Grimoire | the JSON theme bridge at `RootView` | the same bridge, now the documented path: `RGB(hex:)`, `SharedTheme(…)`, `contrastProblems()` |
| Sprig | `ios/App/Theme.swift` | `.sharedTheme(.sprig)`, then `ThemeColor` roles; they are the same system colors |
| Tend | `.tint(.moss)`, `Color.moss` | `.sharedTheme(.tend)`, `ThemeColor.accent` (lighter in dark) |
| Haunt | `Theme.accent`, `sun`, `teal`, `sky` | `.sharedTheme(.haunt)`, `ThemeColor.accent`, `ThemeExtra("sun" / "teal" / "sky")` |

Asked for and not built:

- A text role under 11 pt. `.fine` is 11 pt, the smallest size Apple's own text styles use on iPhone; below it a grid cell's text is not readable, so show fewer words or a count.
- A Dynamic Type cap helper. `.dynamicTypeSize(...DynamicTypeSize.xLarge)` is one line of SwiftUI and one app caps.
- A new `Color` accessor. `SharedTheme.<app>.color(_:)` and `color(extra:)` already return `Color`.
- A long weekday date ("Friday, November 5"). One app draws it.

## Moving from 0.5.0 to 0.5.1

0.5.1 only adds; nothing an app compiles against 0.5.0 changes. Bump `from:` to `0.5.1`, update `Package.resolved`, run `lint/sync`, then drop what the table lists. One value changed: a system theme's light `warning` is `#B45100` (was `#C93400`), so warnings in Sprig, Tend and Haunt are a burnt orange in light mode instead of a red-orange. An orange can't be lighter and keep 4.5:1 on a light card.

`lint/sync` brings one new rule, `shared_ui_named_color`: a named SwiftUI color used as a style (`.foregroundStyle(.red)`, `.fill(.green)`, `.tint(.indigo)`, `Color.orange`). The message names the role for each. It leaves `.white`, `.black` and `.clear` alone (masks, photo overlays, ink on a data color), and `.primary` / `.secondary`: those are right under a system theme and a regex can't see which theme an app has, so in a fixed-theme app write `ThemeColor.text` and `.dim` by hand.

| App | Workaround in the app | Replace with |
| --- | --- | --- |
| Cauldron | `apple/Watch/WatchTheme.swift` and its lint-disable comments | link SharedUI in the Watch target (watchOS 11), `.sharedTheme(.cauldron)`, `ThemeColor` roles |
| Cauldron | `ReasonChips`' own capsule drawing | `FilterChip(title, detail: count, isOn: shown, look: .soft, strikesWhenOff: true)`; the focused chip is `look: .solid`. Focus, the long press and dimming the rest stay in the app |
| Cauldron | the Mac shopping list's hand-built row card | `.cardSurface(.rows)` on the `VStack(spacing: 0)`; its outline stays in the app |
| Sprig | `FilterBar`'s `chip(…)` | `FilterChip(title, systemImage:, isOn:)` |
| Sprig | `QueryChips`' label | `FilterChip(label, trailingSystemImage: "xmark", isOn: true, look: .soft)` |
| Sprig | `ios/Widget/Plate.swift`'s six colors | `.themeOnly(.sprig)` and `ThemeExtra("plateInk" / "brass" / "sage" / "ember" / "bone" / "plateMuted")` |
| Sprig | `.tint(.indigo)`, `.tint(.blue)` on swipe actions | `ThemeExtra("indigo")` (new on `.sprig`), `ThemeColor.info` |
| Sprig, Haunt | `ThemeOverlay.shadowColor.opacity(0.3)` | `ThemeOverlay.liftColor` (the same 12%) |
| Sprig | white on the source badge's color | `RGB(hex:)?.ink.color`, black or white by the badge color |
| Forge | `ExercisePickerView`'s `chip(…)` | `FilterChip(title, isOn:)` (draws 32 pt tall with a 44 pt tap area; it drew 44) |
| Tend | `Tint.soft`, `Tint.mark` | `ThemeColor.<role>.soft()`, `.soft(.mark)`; for an attributed string, `SoftTint.mark.opacity` |
| Tend | `Text.onProminentButton()` and `ProminentLabel` | the same call from SharedUI (on any view) |
| Tend | a light-mode warning that read as an error | nothing to do: the value changed |
| Practice | `Widgets/Plate.swift`'s colors | the `.practice` plate extras: `plateInk`, `brass`, `bone`, `moon`, `plateMuted` |
| Practice | cards drawn with `Space.m` padding and `Radius.control` | `.cardSurface(.compact)` |
| Practice | `Color.mint`, `Color.purple` in the simulator views (the new rule flags them) | add them to `.practice`'s extras |
| Stacks | `StacksWidget/PlateColors.swift` and its allow-list line | the `.stacks` plate extras: `plateInk`, `brass`, `bone`, `ember`, `plateMuted` |
| Haunt | the widget's five private colors | the `.haunt` plate extras: `plateInk`, `brass`, `bone`, `moon`, `plateMuted` |
| Ledger | `.shadow(color: .black.opacity(0.4), …)` on the phone root | `ThemeOverlay.shadowColor` |
| Coinbox, Grimoire, Ledger, Stacks | none for the new rule (it finds nothing in them today) | nothing to drop; the new lint rule is the only change |

Asked for and not built:

- Roles for swipe-action tints. Two apps tint swipe actions, and Ledger already uses `ThemeColor.info`; Sprig's indigo is an extra on its theme.
- A chip row that wraps onto more lines. Every app scrolls its chips sideways; `FilterChip` wraps its own title at accessibility sizes instead.
- An outlined `FilterChip`. Only Cauldron outlines its chips; an off chip is a field fill.
- A lint rule for `.primary` and `.secondary`. They are correct under a system theme, and a regex can't tell which theme an app has.
- Light-mode values on the Watch. watchOS has no light appearance, so every theme draws its dark swatch there.

## Moving from 0.5.1 to 0.5.2

0.5.2 only adds; no existing value changed. Bump `from:` to `0.5.2`, update `Package.resolved`, run `lint/sync` (the rules are unchanged), then drop what the table lists. Nothing looks different until an app takes a row: `.stacks` now has serif titles, but Stacks uses no title role or `.titleFace` yet.

Haunt's sun is now two colors. `sun` is for text and darkens in light mode (`#8A6400`, 4.5:1 on a card). `sunFill` is for what is drawn and not read, and stays yellow in light (`#E5A800`; dark is the same `#EDBD38` as `sun`). It is 1.9:1 on a light card, because no yellow reaches 3:1 there, so it is never text, and a star's or dot's meaning must not rest on it alone (the filled star's shape, the chip's word carry it). A label on a `sunFill` fill is black: `RGB.ink`.

| App | Workaround in the app | Replace with |
| --- | --- | --- |
| Haunt | filled stars, the want dot, the Want button's fill and the map pin in `sun` (dark amber in light mode) | `ThemeExtra("sunFill")` / `SharedTheme.haunt.color(extra: "sunFill")`; keep `sun` for error text and the Want chip's soft-tint label |
| Haunt | `CuisineFamily.color`'s seven literals, the lint-disable comment and its allow-list line | `SharedTheme.haunt.color(extra:)` with `cuisineEastAsian`, `cuisineSoutheastAsian`, `cuisineSouthAsian`, `cuisineLatin`, `cuisineAmerican`, `cuisineCoffee`, `cuisineBars` (the app's values, same in light and dark) |
| Stacks | `Library/CoverCloth.swift` and its allow-list line | `SharedTheme.stacksCloths` (the six extra names, in the app's order) with `SharedTheme.stacks.color(extra:)`, and `ThemeExtra("stampInk")` |
| Stacks | `.font(.system(.title2, design: .serif).weight(.semibold))`, `.font(.system(.body, design: .serif))` | `.titleFace(.title2)`, `.titleFace(.body, bold: false)`, or a title role |
| Stacks | `Pill`'s `Chip(text, systemImage: "chevron.down", …)` with the chevron on the left | `Chip(text, trailingSystemImage: "chevron.down", …)` |
| Stacks | the deleted "Night has no blue" test | nothing: `stacksNightStaysWarm` in SharedUI's tests |

Asked for and not built:

- Literata as `.stacks`'s title face. The app sets Literata only on its drawn covers, at a size scaled to the cover's width; that stays `.custom("Literata", fixedSize:)` in the app. Its screen titles were the system serif, which `titleDesign: .serif` now gives.
- Light-mode values for the cuisine hues. As text they are 2.1 to 3.1:1 on a light card, as they were before; darker values would change how the app looks, which is the app's call. They are marked as decoration, so the contrast test doesn't cover them.

## Moving from 0.5.2 to 0.5.3

0.5.3 adds; no token value changed. Bump `from:` to `0.5.3` (the widget target's too), update `Package.resolved`, run `lint/sync` (the rules are unchanged), then drop what the table lists.

One thing looks different without the app doing anything: a `Chip` with `size: .large` whose text is a number (a digit and no letters: "$147.40", "-12") is now set in the theme's figure design, and shrinks to half size before it truncates. Under a theme with rounded figures (Coinbox) its digits are rounded again, as they were before 0.5.0's large chip replaced the app's own.

A row of `FilterChip`s on iPhone is 44 pt tall, with 6 pt of clear space above and below the drawn 32 pt: the tap area is real layout, because a sideways `ScrollView` clips touches to its own frame. A bar that swaps a hand-drawn chip for `FilterChip` takes 6 pt off its top and bottom padding (Sprig's bar went from 10 to `Space.xs`).

| App | Workaround in the app | Replace with |
| --- | --- | --- |
| Coinbox | `.minimumScaleFactor(0.5)` on `AmountPill`'s chip | nothing: a large chip shrinks before truncating |
| Coinbox | `AmountPill`'s hand-drawn empty amount (dim text on `raised`) | `Chip(text, size: .large).quiet()` (dim text on `field`, a step darker than `raised`); `AmountPill` becomes one expression or goes |
| Stacks | `Pill`'s semibold soft chip while nothing is picked | `Chip(text, trailingSystemImage: "chevron.down").outlined()`: regular weight, text color, thin outline, as the original capsules |
| Cauldron | the clear overlay over each reason chip with `.onTapGesture`, `.onLongPressGesture` and the hand-set accessibility traits and actions | `FilterChip(…) { tap(chip) }.onLongPress("Show only these") { … }`; keep the app's own `accessibilityLabel` and `accessibilityValue` |
| Cauldron | hidden reason chips as a field fill | `look: focused ? .solid : .outlined`: shown is the tint with an accent outline, hidden is an empty outline |
| Almanac | `Font.baskerville(_:bold:relativeTo:)` and its 16 call sites | `.titleFace(size: 24, relativeTo: .title2)` (`bold: false` for the regular weight): the same size on iPhone and the Mac, growing with Dynamic Type |
| Forge | `.font(.subheadline.weight(.semibold))`, `.font(.title.weight(.bold).monospacedDigit())`, `.font(.system(.title, design: .rounded).weight(.bold)).monospacedDigit()` | `.textRole(.secondary, weight: .semibold)`, `.textRole(.figureLarge, weight: .bold)` |
| Practice | `.padding(Space.m).background(Theme.field, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))` | `.insetSurface()`; with `Space.s` and `Radius.small`, `.insetSurface(compact: true)` |
| Practice | the SQL schema cards drawn by hand because `.cardSurface(.compact)` stretches | `.cardSurface(.compact, hugsContent: true)` |
| Sprig, Tend, Haunt, Ledger, Omen, Grimoire | nothing | nothing |

Asked for and not built:

- A `FilterChip` whose 44 pt tap area takes no layout height. A chip row lives in a sideways `ScrollView`, which drops touches outside its frame, so a tap area that isn't layout would be cut off exactly where it is needed. The height is documented above and on `FilterChip.hitHeight`.
- A named neutral tone for chips. The empty amount is the `.quiet()` look instead, so the tones stay the status colors.

## Moving from 0.5.3 to 0.5.4

Additive for every app but two: Almanac, whose theme gains a light appearance (below), and Coinbox, whose one destructive secondary button turns from the accent to the danger color. A widget target still declares SharedUI at the same version as the app's UI package.

New:

- `ThemeOverlay.band`: a column or row set apart (weekend columns, alternate rows).
- `.cardSurface(_:edge:hugsContent:)` with `CardDensity.edgeWidth`: a card with a colored leading edge.
- `SharedTheme.CardStyle` (`.flat`, `.outlined`) with `cardStyle` and `lightCardStyle` on a theme: `Card` and every `.cardSurface(…)` draw the theme's style with no change at the call site. Only Almanac's light appearance is outlined.
- `TitleFace(regular:bold:fallbackRegular:fallbackBold:)` and `FontRegistry.isRegistered(_:)`: a bundled title face that falls back to a system one where the font isn't registered.
- `Button(role: .destructive)` with `.buttonStyle(.secondary)` now reads in the danger color (it was the accent). One existing button changes color: Coinbox's "Clear plan" in `ForecastView.swift` (found by grep on 5 Dec 2026).
- `Chip(…).multicolorSymbol()`: the symbol keeps its own colors.
- `Motion.pressDuration` / `standardDuration` / `settleDuration` / `reducedDuration`.
- The design reference in `docs/reference` and [juice.md](juice.md) for redesigns from a design tool.

### Almanac: direction A, ivory serif

`.almanac` now has a light swatch, so **the app follows the system appearance as soon as it takes 0.5.4**: ivory in light, the unchanged tarot black in dark. To hold a build dark until its screens are ready, add `.preferredColorScheme(.dark)` after `.sharedTheme(.almanac)`.

Light values, and where they differ from the mockup (`design/juice/a.html`) so the contrast tests pass:

| Role | Mockup | Theme | Why |
| --- | --- | --- | --- |
| `background` | `#FAF9F6` (Mac `#FDFCF9`) | `#FAF9F6` | One ground for both platforms |
| `bar`, `raised` | `#EEECE7` | same | |
| `card` | `#FFFFFF` | same | |
| `field` | `#EFEDE8` | same | |
| `line` | `#E7E5DF` | same | |
| `text` | `#161614` | same | 18.1:1 on a card, 17.2:1 on the ground |
| `dim` | `#86857E` | `#6B6A63` | The mockup's is 3.7:1 on a card; this is 5.4:1 on a card, 5.2:1 on the ground, 4.6:1 on a field (`#6E6D66` is 4.4:1 on a field) |
| `faint` | `#B5B3AC` | `#8F8D86` | 2.1:1 on a card became 3.3:1 |
| `accent` | `#E04B31` | `#C23B23` | As text the mockup's is 4.0:1 on a card; this is 5.3:1 on a card, 4.6:1 on a field |
| `accentBright` | | `#D2442B` | White ink on it is 4.6:1 |
| `onAccent` | white | `#FFFFFF` | 5.3:1 on the accent (white on the mockup's `#E04B31` is 4.0:1) |
| `done`, `danger`, `warning`, `info`, `record` | `#2C7A4B` (its video green) and none | `#2C7A4B`, `#B3261E`, `#8A5A00`, `#2F6F7C`, `#8A6400` | 5.3, 6.5, 5.9, 5.7 and 5.4:1 on a card |
| extra `accentFill` | `#E04B31` | `#E04B31` in light, the gold accent in dark | The mockup's vermilion, for fills only: today's circle, the now line. Put `RGB.ink` on it (black, 4.5:1); never set text in it |

| Can drop or change | Use |
| --- | --- |
| Any `.preferredColorScheme(.dark)` or dark-only assumption (a hard-coded dark status bar, an asset drawn for black) | Check each screen in both appearances |
| Today's circle, the now line and the "Today" pill drawn in `ThemeColor.accent` | `ThemeExtra("accentFill")` for the fill, `RGB.ink` of it for the numeral; `ThemeColor.accent` stays for text and buttons |
| A hand-drawn card border or shadow for the ivory look | Nothing: `Card` and `.cardSurface(…)` draw the 1 pt line and the faint shadow in light, flat in dark |
| `Weekend.fill` and its `fillOpacity` in `Look.swift`, or `info.soft()` behind weekend columns (keep `Weekend.contains`, which is date math) | `ThemeOverlay.band.view`, or `.background(ThemeOverlay.band)` |
| The hand-drawn event card in `AgendaList.swift`: the leading and trailing padding, `.background(ThemeColor.card, in: shape)`, the 3 pt `.overlay(alignment: .leading)`, `.clipShape(shape)` and `edgeWidth` | `.cardSurface(.compact, edge: model.color(for: event))`. Its vertical padding is `Space.m`, where the app's was `Space.s`, so each card is 8 pt taller |
| The forecast chip's lost weather colors | `Chip(text, systemImage: forecast.symbol).multicolorSymbol()` |
| "End series" and other destructive secondary buttons that drew in the accent | `Button("End series", role: .destructive) { … }.buttonStyle(.secondary)` |
| Titles: nothing in code. `.titleFace(…)` and the title roles draw Libre Caslon Display once the app bundles it, Baskerville until then | Nothing since 0.5.11: SharedUI carries the font and registers it. The face has one weight, so bold titles draw the regular |

The mockup's primary button and add button are black ink, not the accent. SharedUI's primary button is the accent fill in every theme; that stays, so the one main action is vermilion.

| App | Can drop | Use |
| --- | --- | --- |
| Every other app | Nothing | Before a redesign pass with Juice, follow [juice.md](juice.md) |

## Moving from 0.5.4 to 0.5.5

Additive, and no call site has to change. Three things draw differently: Almanac's band, every destructive secondary button, and the edge of an edged card on an outlined theme.

- `ThemeOverlay.band` is now a value each theme can set (`SharedTheme.band` and `lightBand`, a `BandTint` of a color and an opacity). A theme that sets neither keeps the line color at 45%, so nothing moves for the other twelve themes (`onlyAlmanacTintsItsBand`).
- `Button(role: .destructive)` with `.buttonStyle(.secondary)` gains a 1 pt outline in the danger color. On a theme whose accent is a red, the danger color alone did not tell the button from an ordinary secondary one; the outline does, in every theme (`aDestructiveSecondaryButtonDiffersInFormNotOnlyHue`). Coinbox's "Clear plan" gains the outline; so does Almanac's "End series".
- `.cardSurface(_:edge:)` draws the edge over the card's outline. On an outlined theme (Almanac in light) the 1 pt outline covered the outer point of the 3 pt edge, so 2 pt of color showed; now all 3 pt do (`anEdgeCoversTheOutline`, a pixel test). Flat themes draw as before.
- `Chip.multicolorSymbol()` only colors a symbol that has a multicolor variant, which for weather means the `.fill` names (`cloud.sun.fill`, not `cloud.sun`). An outline name stays one color.
- The reference PNGs in `docs/reference` are cropped to the page, with no empty block at the bottom.

### Almanac

The line color at 45% was 1.08:1 against the ivory ground, too faint to read as a column. `.almanac` now sets a warm gold wash in both appearances. Measured over the theme's own surfaces (WCAG contrast, composited color in brackets):

| Appearance | Band | Over | Band against ground | Text | Dim text |
|---|---|---|---|---|---|
| Light | `D9A441` at 18% | background `FAF9F6` (`F4EAD5`) | 1.13:1 | 15.17:1 | 4.55:1 |
| Light | `D9A441` at 18% | card `FFFFFF` (`F8EFDD`) | 1.14:1 | 15.86:1 | 4.75:1 |
| Dark | `C2A453` at 14% | background (`252012`) | 1.22:1 | 13.91:1 | 5.57:1 |
| Dark | `C2A453` at 14% | card (`2D2719`) | 1.25:1 | 12.71:1 | 5.09:1 |

The accent `C23B23` on the light band over the background is 4.46:1, just under 4.5:1: keep accent-colored text on a band to title sizes, or put it in `ThemeColor.text`. `textReadsOnATintedBandAndTheBandShows` holds text at 7:1, dim text at 4.5:1 and the band at 1.12:1 or more.

| In Almanac | What changes |
|---|---|
| Weekend columns already on `ThemeOverlay.band` | Nothing: they pick up the gold wash on the bump |
| Any remaining `Weekend.fill` or `info.soft()` behind weekend columns | `ThemeOverlay.band`, as in 0.5.4 |
| "End series" (`role: .destructive`, `.secondary`) | Nothing: it gains the outline |
| Edged event cards in light | Nothing: the edge shows its full 3 pt |
| Weather chip symbols | Use the `.fill` names with `.multicolorSymbol()` |

Not fixed: the white cloud of `cloud.sun.fill` is faint on the light chip fill `EFEDE8`. A multicolor symbol's white is the system's, and a darker fill or a hairline for one symbol would change every chip. Keep the chip's text label beside the symbol, so the symbol is never the only carrier of the meaning.

## Moving from 0.5.5 to 0.5.6

Additive: three components and one optional color. Nothing drawn today changes.

- `StatTile("12", label: "Sets")` inside `StatTileRow { … }`: a figure (`figureMedium`, tabular digits) over a caption, centered on a field-colored tile with `Radius.control` corners. The row shares the width equally, `Space.s` apart, and becomes a column at the accessibility text sizes. The value shrinks to 60% before it truncates.
- `IconTile(systemImage:tone:label:)`: an SF Symbol on a 30 pt square (`IconTile.side`, growing with the text size) filled with the tone at `SoftTint.chip`. `IconTile(systemImage:color:label:)` takes a stored color, as `Chip(_:color:)` does. Hidden from VoiceOver unless it has a `label`.
- `.buttonStyle(.primary(compact: true, capsule: true))`: the pill inside a row. A capsule `ButtonMetrics.pillHeight` (32 pt) tall with a subheadline label, in a tap area that is still 44 pt tall, with the same press as every primary button.
- `Swatch.accentPressed`: the fill of a pressed primary button, for a theme that darkens it. No theme sets it, so a pressed button still draws the accent (`thePressedAccentIsTheAccentUnlessAThemeSetsOne`). When set it must carry `onAccent` at 4.5:1; `contrastProblems()` reports it.

Where the apps draw these by hand (grep of the app repos on 5 Dec 2026):

| App | By hand | Shared |
|---|---|---|
| Forge | `StatTile` in `FinishSummaryView.swift` | `StatTile` in a `StatTileRow` (the value is `figureMedium`; it was `headline`) |
| Forge | `IconTile` in `FinishSummaryView.swift`, used in `GuideView.swift` | `IconTile(systemImage:tone:)` (30 pt; it was 30.8) |
| Forge | The accent capsule under "Start" in `StartWorkoutView.swift` | `.buttonStyle(.primary(compact: true, capsule: true))` |
| Haunt | `KindTile` in `HauntKit/Theme.swift`: the same square in a cuisine's color | `IconTile(systemImage:color:)` |

Hoard's Mac `StatsView` draws number tiles too, but leading-aligned with a third line and not on SharedUI: not the same shape. No other app draws a stat tile, an icon tile or an accent pill button.

The `.forge` palette is unchanged. A proposed warmer palette is waiting on the owner's pick; white on its accent `FF4B0C` is 3.35:1 and its line `231F1C` is darker than its raised surface, so it ships with `onAccent` `0B0908` (5.93:1 on the accent, 6.41:1 on `FF5B21`), `accentPressed` `DC440A` (4.61:1) and line `403832` (1.63:1 on the card, where today's line is 1.65:1).

## Moving from 0.5.6 to 0.5.7

Additive: four components. Nothing drawn today changes, and no token or theme value moved. Bump `from:` to `0.5.7`, update `Package.resolved`, run `lint/sync` (the rules are unchanged).

- `SegmentedPill("Status", selection: $status, options: Status.allCases) { $0.label }`: two to five choices in a field-colored capsule at least 44 pt tall. The chosen one sits under a thumb of the accent's mark tint (`SoftTint.mark`) with a 1 pt accent outline and a semibold text-colored label; the others are dim. The thumb slides on `Motion.standard` and jumps under Reduce Motion; a choice plays the `.selection` haptic. Labels wrap at accessibility sizes. VoiceOver reads the group by its title and each choice as a button, the chosen one selected. The label is the text color, not the accent, because accent on the tint is under 4.5:1 in several light themes (`thePillsLabelsRead`).
- `Scrubber(value:accessibilityLabel:step:dragging:valueText:onCommit:preview:)`: a 4 pt line-colored track, an accent fill and a 12 pt thumb that grows to 20 pt while dragged, 44 pt tall. `preview` draws above the thumb while dragging and stays inside the bar; `ScrubberPreview(title:detail:)` is the standard raised label. Letting go calls `onCommit(fraction)`; VoiceOver swipes up and down by `step` and commits each one. Disabled, it is faint and ignores drags.
- `ProgressLine(fraction, thickness:label:)`: a 2 pt (up to 4 pt) capsule track in the line color with an accent fill; any progress above zero shows at least a dot. Hidden from VoiceOver unless given a `label`.
- `UndoToast(title, systemImage:, action:, onDismiss:)`: a raised capsule with a symbol and label as one button, a hairline and a 44 pt X ("Dismiss"), over the light `ThemeOverlay.lift` shadow. Without `onDismiss` it has no X. Show it with `.enters(from: .bottom)`.

What Stacks can drop (read from the app's source on 5 Dec 2026; Stacks' own session makes the change):

| In Stacks | By hand | Shared |
|---|---|---|
| `Book/BookView.swift` | `Picker("Status", …).pickerStyle(.segmented)` | `SegmentedPill("Status", selection: …, options: BookStatus.allCases) { $0.label }` |
| `Reader/ReaderChrome.swift` | `BookScrubber` (track, fill, growing thumb, drag gesture, bubble placement, adjustable action) | `Scrubber(value: progression, accessibilityLabel: "Position in book", step: 10 / pageCount, dragging: $scrubbing, valueText: { page text or percent }, onCommit: scrub) { f in ScrubberPreview(title: chapter(f), detail: pageText(f)) }`; the page and chapter lookups stay in the app. The bubble's page line is the text color now (dim is not tested on `raised`) |
| `Reader/ReaderChrome.swift` | `JumpOffer` | `UndoToast(JumpHistory.label(offer), systemImage: offer.isBack ? "arrow.uturn.backward" : "arrow.uturn.forward", action: onTake, onDismiss: …)`; its shadow becomes the lighter `lift` |
| `Reader/ReaderView.swift` | the "Center page" capsule | `UndoToast("Center page", systemImage: "arrow.left.and.right") { controller?.recenter() }`; it gains the lift shadow |
| `Reader/ContentsView.swift` | private `ProgressLine` | `ProgressLine(read)` (same 2 pt line; the type name is the same, so delete the private one) |
| `Library/CoverWall.swift` | private `ProgressLine`'s 3 pt bar | `ProgressLine(value, thickness: 3)` with the app's own "42% read" text under it |

| App | Can drop | Use |
|---|---|---|
| Every other app | Nothing has to change. A segmented `Picker` may move to `SegmentedPill` when a screen is redesigned | `docs/survey.md` lists where they are |

## Moving from 0.5.7 to 0.5.8

Additive in the API. Two things draw differently with no code change: soft chip labels in the themes listed below, and an on `FilterChip` in the soft or outlined look. Bump `from:` to `0.5.8` (the widget's and every extension's too), update `Package.resolved`, run `lint/sync` (the rules are unchanged).

### Every app: set the app's default theme

`SharedTheme.appDefault` is the theme drawn where no `.sharedTheme` or `.themeOnly` reaches. Until now that was always Midnight Sun, and one of the app's extras drew magenta: Sprig's and Stacks' widgets shipped magenta plates this way, because a widget's `containerBackground` is drawn apart from the view. Set it once, before any view draws:

```swift
@main struct SprigApp: App {
    init() { SharedTheme.appDefault = .sprig }
    …
}

@main struct SprigWidgets: WidgetBundle {
    init() { SharedTheme.appDefault = .sprig }
    …
}
```

A share extension sets it in its view controller's `viewDidLoad`. Keep the `.sharedTheme` at the root and the `.themeOnly` on widget roots; this is the net under them. A workaround such as Sprig's `.containerBackground(for: .widget) { Plate.ink.view.themeOnly(.sprig) }` can go back to `.containerBackground(ThemeExtra("plateInk"), for: .widget)`, but it is correct as it is.

| App | Where to set it |
|---|---|
| Almanac, Omen | the app's `App` and `AlmanacWidget` / `OmenWidget` bundle |
| Cauldron | the app's `App`, and the Watch app's `App` |
| Coinbox, Forge, Ledger, Practice, Haunt, Stacks, Sprig | the app's `App` and the widget bundle; Sprig's and Stacks' share extensions too |
| Grimoire, Tend | the app's `App` (no extensions) |

### Soft chip labels read at 4.5:1

A regular `Chip` is caption text in its tone's color on the same color at 16%. In 14 of the 26 theme appearances some tones missed 4.5:1 on their own tint (down to 3.6:1), most in light mode. The label is now nudged toward the text color, in twentieths, just far enough to read on that tint over a card and over the screen (`Swatch.softInk`). A tone that already read is unchanged, so most dark themes don't move. The same applies to a chip in a stored color (`Chip(name, color:)`): a pale label color darkens on a light card.

An on `FilterChip` in the `.soft` or `.outlined` look draws its accent label the same way, on the accent's 18% tint over any of the screen, bar, card or field colors.

What changes (old → new label color; `filter` is the on soft or outlined `FilterChip`):

| Theme | Changes |
|---|---|
| Midnight Sun, Grimoire light | accent, warning, record `8A5D00→7E5605`; done `1D7A45→1B6C42`; danger `C23030→B12E30`; info `1F5FC4→1E5CBD`; filter `8A5D00→795307` |
| Practice light | accent `5B3FC4→553BB4`; done `17655F→175957`; danger `A82556→93234F`; warning, record `7A5A12→674C16`; info `2F5596→2E5291`; filter `5B3FC4→4A3499` |
| Practice dark | filter `A592F2→AB9AF2` |
| Almanac light | neutral `6B6A63→63625B`; accent `C23B23→B13721`; done `2C7A4B→2A7045`; info `2F6F7C→2E6B77`; record `8A6400→7F5C02`; filter `C23B23→A13320` |
| Sprig, Tend, Haunt light | neutral `6B6B6E→606063`; done `207E39→1B6B30`; danger `D70015→B70012`; warning `B45100→994500`; record `916600→7B5700`; accent Sprig `1F6F62→1D695D`, Haunt `5759D6→4E50C1`; filter Sprig `1F6F62→1C6458`, Tend `2E6B4A→2C6646`, Haunt `5759D6→4B4DB7` |
| Sprig, Tend, Haunt dark | neutral `939399→98989E`; danger `FF453A→FF584E`; info `0A84FF→2F96FF`; filter Sprig `6AA89A→80B5A9`, Haunt `8E90F5→A5A6F7` |
| Stacks light | neutral `656056→5F5B51`; accent `7C5C0B→70550F`; done `3F6B2E→3C612D`; danger `A8432C→953F2B`; warning `8A5A00→7C5306`; info `4A5F6B→485C68`; record `85620B→735711`; filter `7C5C0B→664F13` |
| Stacks dark | neutral `927F5E→9D8865` |
| Forge dark | filter `E8794A→E98458` |
| Ledger dark | danger `D47C68→D5816D` |
| Coinbox, Omen, Cauldron | nothing |

`softChipTextReads`, `softFilterChipTextReads` and `aReadableToneIsLeftAlone` hold this. The chip's fill, the filled and outlined looks, and `Chip.large` (body text, where 3:1 is the bar) are unchanged.

### Also new

- `RGB(hex:)` reads an alpha after the color (`#1F6F62CC`, `#2a8c`, CSS order) and drops it: a stored color is drawn solid. Before, such text gave nil and the fallback color.
- `RGB(resolved:)` and `RGB.readable(on:toward:minimum:)`, for an app that checks a color that is data.
- `SegmentedPill` gives every choice the same width, so the thumb covers the chosen one when a long label wraps at accessibility sizes (an `HStack` gave the long label more room and the thumb slid off it).
- Tests that lay out the components (`RenderedLayoutTests`: a chip row's 44 pt, button heights, the stat row's column at accessibility sizes, the 0.5.7 controls' tap areas) and a CI job that runs every test on an iOS simulator, where the iPhone sizes apply. Locally: `scripts/check --ios`, which makes a simulator of its own (`shared-ui-tests`) and runs it headless.

| App | Can drop | Use |
|---|---|---|
| Sprig | the widget's `containerBackground` workaround (optional) | `SharedTheme.appDefault = .sprig` in the app and widget bundle |
| Stacks | whatever the widget magenta fix added (commit up to `8a3c999`), if it was a `.themeOnly` on the container background (optional) | `SharedTheme.appDefault = .stacks` |
| Ledger | nothing to drop: its Mac popovers in `MacRootView` and `IssueDetailView` set no theme (found by reading, not run), so they may draw Midnight Sun today | `SharedTheme.appDefault = .ledger` covers them |
| Every app | nothing else | |

## Moving from 0.5.8 to 0.5.9

Additive in the API. Only Forge draws differently: its theme is now Studio Glass. Every other theme draws exactly as
in 0.5.8 (its reference HTML changed only in CSS variables that fall back to the old values; its PNG is unchanged).
Bump `from:` to `0.5.9`, update `Package.resolved`, run `lint/sync` (the rules are unchanged).

### Forge: Studio Glass

The palette moves from oxblood to a warm near-black with a brighter vermilion (`background 140A0C→0B0908`, `card
221216→161412`, `accent E8794A→FF4B0C`, `done 86D3AA→FF4B0C`, pressed accent `DC440A`; the rest in
[docs/reference/forge.html](reference/forge.html)). What Forge gets with no code change:

- **The screen ground** (`.sharedTheme`, `.listSurface()`, `.screenSurface()`) is a gradient `100D0C→070606` with the
  accent glowing near the top trailing corner (`SharedTheme.Ambient`).
- **Cards** (`Card`, every `.cardSurface`) are cream `FFF8F0` at 4.5% with a 1 pt cream hairline at 10%, corners 22
  (compact 16). **List rows** with `.listRowBackground(ThemeColor.card.view)` get the same see-through fill; the
  section's corners stay the system's.
- **StatTile** is cream at 7% inside its card, with the hairline and 16 pt corners.
- **Primary buttons** glow: the accent at 35%, 18 blur, 6 down. `.primary(capsule: true)` without `compact` is now a
  full-width 44 pt capsule (it was a 32 pt full-width pill; no app used it).
- **Reduce Transparency** draws cards, rows and tiles opaque (`card`, `field`) outlined in the line color.

What changed from the mockup, and why:

- **No backdrop blur.** Behind a card is only the screen's gradient and glow, which a blur leaves as they are; a
  material would add its own gray, which no contrast test can see. The cards look the same and stay checkable.
- **The glow is 13%, not 16%.** At 16% the accent (and done) on a card sitting under the glow's center read 4.35:1;
  at 13% they read 4.55:1. `GlassTests` checks every card pair on the flat ground, both ends of the gradient and
  the glow's center, and the tile's text over each.
- **The stat tile is 7%, not 5%,** so it sits above the card as field does; its hairline is the card's 10%.

What Forge still draws itself:

- the rest bar: `Capsule().fill(ThemeColor.accent.soft(.chip))` (16%, the nearest shared tint to the mockup's 14%)
  with a 1 pt `strokeBorder` in `ThemeColor.accent`; a 42% outline would be an opacity on a role, which AGENTS.md
  rules out. If a second app wants this capsule, it becomes a shared component;
- ticked rows: `.listRowBackground(ThemeColor.done.soft(.mark).view)` (done is the accent, at 18%).

### Everyone else

- `CardStyle` has a third case, `.glass`. Code that switches over it exhaustively needs a `default` (no app does).
- `ThemeColor.card.view` is now a view that reads the theme (it was `Rectangle().fill`); it draws the same in every
  theme without glass.

| App | 0.5.9 |
|---|---|
| Forge | bump; check the screens in the simulator, then on the phone with Reduce Transparency on and off |
| others | nothing needed; bump with the next release |

## Moving from 0.5.9 to 0.5.10

Additive in the API. Only Forge draws differently. Bump `from:` to `0.5.10`, update `Package.resolved`, run
`lint/sync` (the rules are unchanged). These are fixes from Forge's first real use of Studio Glass.

- **Fields are glass too.** In a glass theme, `ThemeColor.field` is the cream tint at 7% (as a stat tile is), so
  inputs, secondary buttons, inset surfaces and the pill's track no longer show as dark holes in a glass card.
  Under Reduce Transparency they are the opaque field again.
- **Accent text on a field: `ThemeColor.accent.onField`.** A see-through field inside a card under the glow is
  brighter than the opaque one, and the accent reads only 3.7:1 there. `onField` nudges the role toward the text
  color just enough (Forge's accent `FF4B0C` becomes `FC7442` on a field). Secondary buttons use it already; use it
  for any accent or status text you put on `ThemeColor.field`. In every other theme it is the role unchanged.
- **`.bottomBarSurface()`** for a button on the bottom edge (`.safeAreaInset(edge: .bottom)`): the bar color through
  the home indicator, or in Forge a fade from clear into the gradient's bottom color. Replaces `.background(.bar)`,
  which drew a flat strip across the glow.
- **Row buttons glow softer.** A compact primary (a row's Start) glows at 40% of the big button's glow
  (`Glass.compactGlowScale`); a dashboard question asks him whether to keep that.
- **Don't paint the screen yourself.** `.background(ThemeColor.background)` on a screen hides a glass theme's
  glow; use `.screenSurface()` (or `.listSurface()` on a List). It draws the same in every other theme, so it is
  safe to switch now. Sites today: practice 13, grimoire 8, haunt 5, sprig 5, stacks 4, and one each in almanac,
  cauldron, ledger and tend (some may be a sheet or a cell rather than a screen: check each).
- **Not changed:** the Mac sidebar and the list column keep their system or flat grounds; only the detail pane
  glows. Reduce Transparency has been checked in tests only, not on a device.

| App | 0.5.10 |
|---|---|
| Forge | bump; Done on the summary to `.bottomBarSurface()`; any accent text on a field to `.onField` |
| others | nothing needed; move screen grounds to `.screenSurface()` when next on the code |

## Moving from 0.5.10 to 0.5.11

Additive. SharedUI now carries **Libre Caslon Display** (SIL Open Font License 1.1; the licence sits beside the file
in `Sources/SharedUI/Resources/Fonts`) and registers it for the process the first time a title asks for it. Almanac's
titles draw in it from this version on, in the app on iPhone and the Mac, with nothing added to the app: no font
file in the target, no `UIAppFonts`, no `ATSApplicationFontsPath`. This replaces the 0.5.4 plan of bundling the file
in each Almanac target (if Almanac added it already, remove it; registering twice is harmless but redundant).
Baskerville stays the fallback if the file can't load. The face has one weight, so bold titles draw the regular, and no
italic. Almanac's widget draws no Caslon: its text is `Font.drawing` serif with italics, not the title face.

`FontRegistry.registerBundledFonts()` registers it ahead of time, for an app that measures title text before the
first view draws; nothing else needs it.

| App | 0.5.11 |
|---|---|
| Almanac | bump; look at a title on the phone and the Mac; drop any font file and `UIAppFonts` entry added for it |
| others | nothing; the font file (100 KB) ships in every app that links SharedUI |

## Moving from 0.5.11 to 0.5.12

Additive. `FilterChip(…).tint("extraName")` draws a chip in one of the theme's extras instead of the accent, for a
row of filters colored by group: off is the extra's soft tint (16%) with its label in the extra, on is the extra's
solid fill with a black or white label, whichever reads better (`FilterChip.filledInk(on:in:)`). Labels move toward
the text color where the extra would read under 4.5:1 on its tint. An `.outlined` tinted chip stays a clear outline
when off and takes the extra's outline when on.

`.sprig` gains the topic group colors from his Juice pick (direction A): `topicTech` (sage), `topicIdeas` (indigo),
`topicLife` (ember), `topicMaking` (brass) and `topicOther` (gray), each with a dark and a light value. The tags on
Inbox rows use the same names: `Chip(topic, color: ThemeExtra("topicIdeas").resolve(in: environment))`, or the
extra by name through `theme.extra(_:for:)`. `TintedFilterChipTests` checks every label at 4.5:1 in both appearances.

| App | 0.5.12 |
|---|---|
| Sprig | bump; the topic filter becomes a wrapping grid of `FilterChip(topic, isOn:…).tint(group)` in the order of the four groups, Other last; Format and length stay `look: .outlined` |
| others | nothing |

## Moving from 0.5.12 to 0.5.13

**Grimoire** becomes Quiet Studio, its Juice pick (direction 3, `gen_4GR3x1jXMKbSvdFh0NkI763R`): cool graphite grounds
and a clear blue accent in both appearances, replacing the Midnight Sun gold. Every value is as the mockup draws it
(`scripts/juice-palette` proposed no change) except dark `raised`, moved from `#282F3C` to `#242A35` so the line
color stays lighter than it. info is the accent; record is warning. The extras keep their names with new values: tag
`#B794F4` / `#6E3BB8`, code `#F09C67` / `#A64714`, codeBackground `#1C212B` / `#ECEEF2`. A tag chip is
`Chip(tag, color: …)`'s soft tint, nothing new. Cards are now `.outlined` in both appearances (a 1 pt line and a
faint shadow). Titles stay the system sans until Plus Jakarta Sans is bundled, which waits on the owner's yes to
download it; when it lands, the title face changes with no app code.

Two additions, for any app:

- `CardDensity.roomy`: `Space.xl` (24) padding, `Radius.card` corners. `.cardSurface(.roomy)` for a journal day or a
  page body on a wide screen.
- `.editHighlight(isEditing:isHovered:)`: a row edited in place. Hovered, it sits on the field color with
  `Radius.small` corners; editing, it adds a 1 pt accent outline and a 3 pt ring of the accent at 16% outside it. It
  never changes the row's size; leave at least `Space.xs` between rows for the ring.

Not added: a linked-references group is a `Card` with a `SectionLabel` (or a footnote date over the rows) and block
rows; no component of its own.

| App | 0.5.13 |
|---|---|
| Grimoire | bump; journal days and page bodies to `.cardSurface(.roomy)`; the block being edited and block hover to `.editHighlight`; drop any hand-drawn outline, ring or card border; check that nothing hard-codes the old gold |
| others | nothing |

## Moving from 0.5.13 to 0.5.14

**Ledger**'s cards are outlined (`cardStyle: .outlined`: a 1 pt line and a faint shadow), as its Juice pick (direction
A, vault compact rows, `gen_e1r2pRE3Uue3-upWp8pyakzU`) draws them. Every `Card` and `.cardSurface(…)` draws it; the
palette is unchanged.

**List sections don't get the outline**, in Ledger or any outlined theme. `.listRowBackground(ThemeColor.card.view)`
fills one row at a time, and SwiftUI gives no way to draw around a whole section (the system clips it to its own
corners), so an outline drawn per row would double up between rows and miss the corners. Where a group's outline
matters, lay the group out as `.cardSurface(.rows)` in a `ScrollView`/`LazyVStack`, with `Divider().overlay(ThemeColor.line)`
or the row's own separator between rows: that draws the theme's outline. Keep a `List` where the platform's list
behavior matters more (selection, swipe actions, reordering, very long lists), and accept no outline there. Never
draw the hairline by hand.

| App | 0.5.14 |
|---|---|
| Ledger | bump; groups that should show the outline move from `List` sections to `.cardSurface(.rows)`, or stay sections without it |
| others | nothing |

## Moving from 0.5.14 to 0.5.15

The web reference catches up with 0.5.13: `docs/reference/tokens.css` (and each theme's HTML) gains `.card.roomy`
(`--space-xl` padding, card radius) and `.edit-highlight`, with `.hovered` (or `:hover`) and `.editing` states: the
field fill at `--radius-small`, and while editing a 1 px accent outline inside and a 3 px ring of the accent at
`--soft-chip` outside, so the row never changes size. Nothing changes in Swift.

| App | 0.5.15 |
|---|---|
| Grimoire | its web view takes the new `tokens.css` and moves day cards to `.card.roomy` and blocks to `.edit-highlight` |
| others | nothing |

## Moving from 0.5.15 to 0.5.16

Grimoire's titles are **Plus Jakarta Sans** (his yes, 5 Dec 2026), as Quiet Studio draws them: SemiBold for the title
roles, Bold where a title is bold. SharedUI carries both files (SIL Open Font License 1.1; the licence sits beside them
in `Sources/SharedUI/Resources/Fonts`) and registers them the first time a title asks, as it does Libre Caslon
Display, so the apps need nothing: no font file in the target, no `UIAppFonts`. Helvetica Neue is the fallback if the
files can't load. About 260 KB more in every app that links SharedUI.

For a web view whose content security policy allows only its own origin, the web fonts are in
`docs/reference/fonts/` (`PlusJakartaSans-SemiBold.woff2`, `PlusJakartaSans-Bold.woff2` and the licence). Vendor
them next to `grimoire.html`'s CSS; its `@font-face` block names one family, `'PlusJakartaSans-SemiBold'`, with the
SemiBold file up to weight 650 and the Bold file above, so titles never take a synthesized bold.

| App | 0.5.16 |
|---|---|
| Grimoire | bump; nothing in the apps; the web view vendors `docs/reference/fonts/*.woff2` with the faces block from `grimoire.html` |
| others | nothing |

## Moving from 0.5.16 to 0.5.17

Three Juice picks land, all additive:

- **Cauldron** (direction B, one-line rows): cards are outlined (`cardStyle: .outlined`, a 1 pt line and a faint
  shadow) on every aisle and prep group, and the theme gains `reason1` to `reason6`, the reason tags' colors: dinner
  `#D49A89`, breakfast `#C9B37C`, snacks `#9BB89E` from the mockup, then slate `#9AAFC9`, mauve `#C29ABB` and teal
  `#8DBDB6` in the same muted family. Draw a reason as `Chip(reason, color: ThemeExtra("reason\(n)").resolve(in: environment))`
  (soft) with `n` from a stable hash of the reason (not `hashValue`, which changes between launches); "no reason" stays
  a neutral chip. Each reads at 4.5:1 on its own tint on a card and on the screen, as drawn (`CauldronReasonTests`).
- **Haunt** (direction A, Nocturne): `accentBright` in dark is the softer violet `#B3B6F9` (was the accent,
  `#8E90F5`), so a primary button's gradient ends lighter. Nothing else changes. Not added: a month calendar grid.
  Haunt keeps its own; if Almanac comes to need one too, it moves here with both apps' measures.
- **Coinbox** (direction C, readable rows): `ProgressLine(fraction, tone: .done / .warning / .danger)` fills by
  status; the default stays `.accent`.

| App | 0.5.17 |
|---|---|
| Cauldron | bump; reason tags to the `reason…` extras; drop any hand-drawn card border |
| Haunt | bump; nothing in code |
| Coinbox | bump; category lines to `ProgressLine(…, tone:)` by funding status |
| others | nothing |

## Moving from 0.5.17 to 0.5.18

Two more Juice picks, values only:

- **Tend** (direction C, "One clear Keep", `gen_h5glJwzeB4nv6QlXxCw5GRZY`): still a system theme (the platform's
  grounds, lines and text), with a leaf green accent and its own status colors. Dark: accent `#8EE06C`, accentBright
  `#A8F088`, onAccent `#0B2012`, done `#32D75B`, danger `#FF4D42`, warning `#FFB340`, info `#409CFF`, record
  `#FFD60A`. Light: accent `#226B44`, accentBright `#2B8253`, onAccent white, done `#1E7B34`, danger `#C81E2B`,
  warning `#A34E00`, info `#0047CC`, record `#855B00`. Every value as drawn. Figures stay the system sans; draw
  the "4 left" count as a figure (tabular digits), not monospaced.
- **Practice** (direction B, "edged cards", `gen_KroJTo-kMBUEURoX2AI4izeY`): dark is redrawn, light is unchanged.
  Card `#191528`, field `#241E38`, line `#2A2440`, text `#EDEAF5`, dim `#A8A1C0`, faint `#7E7799`, accentBright
  `#B9A8FA`, onAccent `#120D24`, done `#76C7C0`, danger `#E87D9D`, warning and record `#DEC07B`, info `#8EB2EB`.
  One value moved from the mockup: raised is `#28223E`, not `#2C2544`, so the line color stays lighter than it (as
  in Grimoire). Background, bar, accent and the step-kind extras are unchanged.

| App | 0.5.18 |
|---|---|
| Tend | bump; nothing in code |
| Practice | bump; nothing in code |
| others | nothing |

## Moving from 0.5.18 to 0.5.19

A fix, found by Practice: an edged card (`.cardSurface(_:edge:)`) took every tap meant for the buttons inside it,
because its edge was a fill of the whole card that a mask only hid. The edge, the card's outline and the edit
highlight's ring no longer take taps. Nothing draws differently.

| App | 0.5.19 |
|---|---|
| Practice | bump (its redesign puts buttons in edged cards) |
| any app with a button inside an edged card | bump |
| others | nothing |

## Moving from 0.5.19 to 0.5.20

Two pieces, both asked for by Grimoire:

- `StatusToast(message, systemImage:)`: a message that clears itself, with nothing to do ("Synced", "Saved"). It
  is `UndoToast`'s capsule with no button; the app clears it and posts a VoiceOver announcement with the same text.
  On the web, `.status-toast` in docs/reference.
- A title face can name a semibold face: `TitleFace(regular:semibold:bold:…)`. The title roles (semibold) then draw
  in it, and only display and figureHero (bold) take `bold`. `.grimoire` names Plus Jakarta Sans SemiBold, so
  Grimoire's titles are the mockup's 600 rather than Bold. A face without `semibold` draws as before.

| App | 0.5.20 |
|---|---|
| Grimoire | bump; swap RootView's hand-drawn status toast for `StatusToast`, and drop `bold: false` where it only asked for SemiBold |
| others | nothing |

## Moving from 0.5.20 to 0.6.0: the component overhaul

The owner asked for a full component overhaul (6 Dec 2026). Two Juice component sheets of every shared piece
(`design/juice/a.html`, `gen_mCj5Esj8RtmC-4LcJzRB23Zb`, the base; `b.html`, `gen_8gRQgvKeNiQ9_nm9GhFJeZOF`, for its
grouped stepper and date rows) were drawn from the brief. They agreed with the existing buttons, chips, filter chips,
cards, tiles, SegmentedPill, Scrubber, ProgressLine and toasts, so those are unchanged. What the sheets added are the
pieces every app was still building by hand (a survey of the twelve apps is in `design/juice/gaps.md`). They are new
in 0.6.0, nothing old is removed, and nothing changes until an app uses them:

| Piece | Replaces | Use |
|---|---|---|
| `RowGroup { … }` with `ListRow`, `ToggleRow`, `CheckRow`, `StepperRow`, `DateRow`, `PickerRow` (the last two not on watchOS) | each app's own row structs (IssueRow, PlanRow, ItemRow, ReadingRow, WorkoutRow…), hand-drawn chevrons, raw `Toggle`/`Stepper`/`DatePicker` rows | `RowGroup { ListRow("Budget", value: "$420", chevron: true) }`: the card, 44 pt rows, inset hairlines. `leading:` or `trailing:` by name for an `IconTile` or a control |
| `CheckCircle` | CheckMark, hand-drawn circles and squares | inside `CheckRow`, or a row of your own |
| `.toggleStyle(.themed)` | system switches tinted by hand | `ToggleRow` uses it |
| `CardHeader(title, actionTitle:action:)` | a card's title line with "See all" | first thing in a `Card` |
| `.fieldSurface(error:)`, `SearchField`, `NoteField` | bare `TextField`s, AddBar, AmountField, ValueField chrome | `TextField(…).fieldSurface()`; the error message sits under the field |
| `StepperControl` | hand-made − / + | for a row an app lays out itself |
| `Notice(title, message:, tone:, actionTitle:action:, onDismiss:)` | Banner, ProblemBanner, ConflictBanner, JobBanner, BannerRow | `tone: .info / .warning / .danger / .done` |
| `.badgeCount(n)` | none yet | on an icon button |
| `.buttonStyle(.icon)` / `.icon(prominent: true)` | square symbol buttons drawn by hand | 44 × 44; give it an accessibility label |
| `ProgressRing(fraction)` | none yet | a goal's one number on a card |
| `SheetHeader`, `.sheetActions(onCancel:onDone:)`, `.themedSheet(detents:)` | the Cancel/Done toolbar pair and detents repeated in every sheet | `.sheetActions` in a sheet with a `NavigationStack`, `SheetHeader` in one without |
| `CollapsibleSectionLabel(title, count:, isExpanded:)` | group headers with a rotating chevron | above a `RowGroup` you can fold |

Swipe actions stay SwiftUI's own: tint them with roles, `.tint(ThemeColor.danger)` for delete and
`.tint(ThemeColor.warning)` for archive. On the web, docs/reference has every piece as CSS (`.row`, `.toggle`,
`.check-circle`, `.field`, `.stepper`, `.notice`, `.badge`, `.icon-button`, `.ring`, `.sheet`, `.card-header`).

Each app, from the survey (`design/juice/gaps.md`; grep counts, so check each screen):

| App | 0.6.0 |
|---|---|
| Ledger | rows (IssueRow and its group header), sheet toolbars, swipe tints, the search wrapper, steppers and date rows |
| Coinbox | PlanRow and its rows, sheet toolbars, swipe tints, AmountField's chrome, the forecast's check circle, toggles and date rows |
| Cauldron | rows (its hand-drawn chevron), the AddBar and MacAddBar fields, CheckMark, sheet toolbars, swipe tints, the supplements stepper |
| Forge | WorkoutRow, ValueField's chrome, the workout's check circles, sheet toolbars, swipe tints, toggles, steppers, date rows |
| Grimoire | rows and swipe tints in its lists, the references group header |
| Haunt | PhoneRow, ProblemBanner, swipe tints, toggles |
| Sprig | ItemRow, the pick card's check, sheet toolbars, swipe tints |
| Stacks | ReadingRow, BandHeader, the reader settings' toggles and stepper, sheet toolbars |
| Tend | its pending rows, the check in Shared.swift, ConflictBanner, JobBanner and CloseLookCallout, sheet toolbars |
| Practice | its plan rows, BannerRow, the plan's check circles, swipe tints, toggles |
| Almanac | its Banner, the day and event sheets' toolbars, toggles, date rows |
| Omen | its rows |

## Moving from 0.6.0 to 0.6.1

- `.hecate`: dark only, its own near-black greys with a violet accent (`#A893F0`), for Hecate (0.13.0; before, the system look).
- Chips are roomier, as both overhaul sheets drew them: `Space.m` at the sides and `Space.xs` above and below (was
  `Space.s` and `Space.xxs`), so on iPhone a regular chip is about 24 pt tall instead of 20. A row that fitted its chips with
  nothing to spare may now wrap or truncate one: look at each screen with chips.
- `SheetHeader`'s Cancel and Done and `StepperControl`'s − and + now take 44 pt taps (the − and + are drawn 44 wide).
- Where the existing pieces and the sheets differ, after a written comparison: the sheets drew the chips roomier
  (taken, above) and the Scrubber's thumb 14 pt (kept at 12, the brief's value, so a thumb doesn't cover the text
  beside it). Buttons, filter chips (32 tall), cards (16/12 and compact 12/10, the 3 pt edge), StatTile, IconTile
  (30 pt at 16%), SegmentedPill, ProgressLine, UndoToast and StatusToast match.

| App | 0.6.1 |
|---|---|
| Hecate | swap the app-local `SharedTheme.system(…)` for `.hecate` |
| every app with chips | look at the screens with chips |

## Moving from 0.6.1 to 0.6.2

Asked for by Ledger, whose picked issue row (direction A) `ListRow` couldn't draw:

- `ListRow(…).overline("MOR-412")`: a dim line in tabular digits above the title.
- `ListRow(…).done()`: the title dim and struck through, as `CheckRow` draws it (a closed issue).
- `ListRow(…).titleLineLimit(1)`: a one-line title for a dense list (2 by default).
- The stepper's − and + are now drawn 44 pt wide, so each is a whole target (tested). The control grows from about
  108 to 124 pt wide: check a row that fitted it exactly.

| App | 0.6.2 |
|---|---|
| Ledger | swap PhoneIssueRow for `ListRow(title).overline(id).done(isClosed).titleLineLimit(1)` |
| others | take it with 0.6.1's overhaul; nothing more |

## Moving from 0.6.2 to 0.6.3

The gaps the first apps found while taking the overhaul:

- `ListRow`'s trailing control keeps its own width (Tend: a trailing "Undecided" wrapped a letter a line, a chip
  truncated to "L…"). Drop any `.fixedSize()` you added on it. A trailing view meant to stretch or shrink (a
  `Spacer`, a `maxWidth: .infinity` frame, text meant to truncate) now takes its ideal width instead: give it a
  fixed `frame(width:)` or move it into the title.
- A row drawn `.done()` reads "Done" to VoiceOver; any other row keeps its own value.
- `ListRowFrame { … }`: the row frame on its own (44 pt, the row padding, raised when selected), for a row whose
  content `ListRow` can't take (Sprig's ItemRow: a starred headline, a highlighted search passage, a spinner, a
  topic chip). Use it instead of a row of your own so the padding matches.
- `.rowsInList()` on a `Form` or `List`: rows drop their own padding and take the list's insets, so `ToggleRow`,
  `StepperRow` and `ListRow` line up with the form's own rows (Forge).
- `StepperRow(…, format:)` and `StepperControl(…, format:)`: show the value as text ("1:30") instead of a bare
  number; VoiceOver reads the same text (Forge's rest timer).
- `DateRow(…, in: range)`: a ranged date picker (Forge's Ended and Day).
- `ListRow.overline(_: Text)`: an overline with a styled part, such as a due date that's today or overdue in the
  danger color: `.overline(Text("MOR-412  ") + Text("Today").foregroundStyle(ThemeColor.danger))` (Ledger).
- `.fieldSurface(error:, isFocused:)`: pass the field's focus state and the outline is the accent while editing
  (Forge's ValueField drew its own).

| App | 0.6.3 |
|---|---|
| Forge | `.rowsInList()` on the forms, then `ToggleRow`/`StepperRow` there; `format:` on the rest stepper; `DateRow(in:)` for Ended and Day; drop the hand-drawn focus outline for `isFocused:` |
| Sprig | ItemRow's body in `ListRowFrame` |
| Ledger | `.overline(Text)` to color a due or overdue date |
| Tend | drop the `.fixedSize()` on the trailing mark; `.done()` (0.6.2) for decided and dropped titles |
| others | nothing more |

## Moving from 0.6.3 to 0.6.4

No API change: tests that prove 0.6.3's fixes (a trailing chip keeps its full width beside a long title, rows in a
list lose exactly their padding, `ListRowFrame` is a row, VoiceOver reads a stepper's formatted value and "Done",
the field outline's focus and error colors, `DateRow`'s range), and the `ListRow` doc comment now points at
`.rowsInList()`. Its squeeze test failed on iOS (the row was laid out without a window); skip 0.6.4.

## Moving from 0.6.4 to 0.6.5

No API change: the squeeze test lays the row out in a window on iOS and passes there. Take 0.6.5 where you'd take
0.6.3 or 0.6.4.

## Moving from 0.6.5 to 0.6.6

`SharedTheme.system(…, cardStyle:)`: a system theme can ask for outlined cards. `.hecate` does: on the Mac the
system's dark card color sits almost on the window's, so its dark screens of cards lost them. Hecate can drop its
`lookCard()` for `.cardSurface(.compact)` (or the density it uses). Other apps: nothing to do.

## Moving from 0.6.6 to 0.6.7

No API change. On the Mac, a stroked capsule with continuous corners drew small flat notches at both ends (Practice
saw them on the themed toggle). The themed toggle, outlined `Chip`, outlined `FilterChip`, `SegmentedPill` and
capsule buttons now draw circular capsules, which stroke cleanly; a test keeps every stroked capsule circular. In an
app's own code, stroke `Capsule(style: .circular)`, not `Capsule()`.

## Moving from 0.6.7 to 0.6.8

No API change. A capsule button that drew an outline would have drawn a rounded rectangle around its capsule fill;
it now outlines the capsule. No public style reaches that case today (only `.primary` takes `capsule:`, and only a
destructive non-primary button is outlined), so nothing on screen changes. The capsule test is stricter: every capsule is circular unless
the same line only fills it.

## Moving from 0.6.8 to 0.6.9

No API change. From Almanac:
- In a `.rowsInList()` Form or List, rows no longer add their own 44 pt minimum height on top of the list's insets.
  `ToggleRow` and `DateRow` were about 20 pt taller than the form's own rows; now they match. Outside a list rows
  are still at least 44 pt.
- A `Notice` is opaque: its tint sits on the card color, so a notice floated over other content (Almanac's
  sample-data banner over the calendar) no longer shows it through. Drop any card background you put under one.
- `SearchField` sets the plain text field style on its own field, so on the Mac its text no longer sits high
  (Grimoire). Drop any `.textFieldStyle(.plain)` you added.

## Moving from 0.6.9 to 0.6.10

No API change. A `Notice` with an action puts it at the end of the text's line when there is room (a Mac window),
and under the message when there isn't (a phone, or text that wraps), so a wide notice is no longer a tall box with
its action alone on a line (Tend).

## Moving from 0.6.10 to 0.7.0

Dropdowns, filters and table controls, shared and restylable per app (the audit is in
[design/controls/audit.md](../design/controls/audit.md), the look in `design/controls/a.html`).

**What changes on screen with no code change.** Only in Sprig: its theme now has rounded, compact controls, so its
`FilterChip`s and `SegmentedPill`s draw as rounded rectangles 28 pt tall instead of 32 pt capsules. A `FilterChip`
with no `outline:` now takes the theme's control shape; every other theme's is still the capsule. On the Mac a
`FilterChip` and a `MenuChip` are both 28 pt.

**New**, each replacing something apps drew by hand:

| Use | In place of |
| --- | --- |
| `MenuChip("Genre", selection: $genres, options:) { $0.name }`: a chip that opens a menu. A `Set` picks several (the menu stays open while you tick, and ends with Clear), an optional value picks one or none, a plain value with `resting:` picks one. `MenuChip(title, value:, isActive:) { menu }` takes a menu of your own | Haunt `MenuChip`, Stacks `Pill`, Ledger's filter `chip()`, Coinbox's accounts chip |
| `FilterBar(count:, clear:) { chips } trailing: { SortMenu(…) }`: chips that scroll, the sort pinned at the end, the count and Clear under them. `.filterBarStyle(.inline)` puts it all on one line | Stacks `FilterBar`, Haunt's filter row, Ledger's filter bar, Sprig's `FilterBar` |
| `SortMenu(selection:, options:, ascending:, resting:) { $0.name }`: "Recently added ↓" | Stacks' sort `Menu`, Haunt `SortChip` |
| `Dropdown("Status", selection:, options:) { $0.name }`: a value you change, on the control ground. `.optionImage { $0.symbol }`; more than 15 options (or `sections:`, or `.searchable()`) open a searchable list | a raw `Picker` or a bare text `Menu` outside a form (Ledger quick add, Coinbox's account picker) |
| `PickerRow` now takes `sections:`, `.optionImage`, `.searchable()` and `.keyHint("S")` (a key cap after the title on the Mac) | Ledger's property card rows, Coinbox `CategoryPicker`, Haunt's place picker |
| `OptionList(title, selection:, sections:) { $0.name }`: the searchable list on its own, for a popover or sheet you present | Ledger's parent popover |
| `.sharedTable()` on a SwiftUI `Table`: the card ground, the accent selection, stripes from the theme | `.scrollContentBackground(.hidden)` alone (Coinbox Register, Stacks BookTable, Haunt places) |
| `SelectionBar(count:, onClear:) { actions }`: "3 selected · Approve · Delete" on the accent | Coinbox's selection header of bordered buttons |
| `ColumnHeaderRow { ColumnHeader("Title", isSorted:, ascending:) { … } }` and `TableFooter("12 rows", note:)` over and under rows a list draws itself | Ledger's Mac list, which had no headers |
| `CheckBox(isOn:, label:)`: a square check for a row's selection | the system `.checkbox` toggle (Coinbox), Cauldron's square check |
| `SegmentedPill` takes `.segmentImage(iconOnly:) { symbol }`, `.controlSize(.small)` for a toolbar, and up to 12 options (more than five scroll) | a raw segmented `Picker` (Stacks and Ledger layout, Coinbox, Practice, Grimoire, Almanac) |
| `CollapsibleSectionLabel(…).action("Add", systemImage: "plus") { … }` | Ledger `GroupHeader` |
| `.disclosureGroupStyle(.themed)` on a screen or the app: every `DisclosureGroup` below draws as a themed collapsible group with a 44 pt header | raw `DisclosureGroup`s (Practice, Cauldron) |
| `FlowLayout { chips }`: chips that wrap | Sprig, Cauldron and Tend's own flow layouts |

**Restyling, three layers, each over the one before:**

1. The theme's `controls: ControlLook(shape:, density:, active:, resting:, indicator:, tableStripes:)` in
   `Themes.swift`: `.capsule`, `.rounded` or `.square`; `.compact`, `.regular` or `.roomy`; on shows `.solid`,
   `.soft`, `.outlined` or `.underline`; off is `.filled`, `.outlined` or `.plain`. Ask here for a change to an
   app's theme, as with colors.
2. A style for one kind of control, set high in the app or on one screen: `.menuChipStyle(_:)`,
   `.dropdownStyle(_:)`, `.filterBarStyle(_:)`. Shared ones: `.themed` (the default), `.plain` (menu chip, no
   ground), `.valueOnly` (dropdown), `.inline` (filter bar). An app's own style conforms to `MenuChipStyle` (or
   `DropdownStyle`, `FilterBarStyle`) and draws the parts it is given; `.controlSurface(isActive:)` paints the
   theme's ground for it. The control keeps its menu, its 44 pt target and what VoiceOver reads.
3. `.controlLook { $0.density = .compact }` (or a whole `ControlLook`) on one view, for one toolbar.

Not on watchOS: `MenuChip`, `FilterBar`, `SortMenu`, `Dropdown`, `OptionList`, `SelectionBar`, `.sharedTable()`
and the themed disclosure style need menus, popovers or tables the Watch doesn't have. `ControlLook`, `FlowLayout`,
`CheckBox` and the column headers build there.

Moving over: replace the app's own chip-with-menu, filter row, sort menu and selection bar with these, delete the
app's copies, and look at the screen in both appearances.

## Moving from 0.7.0 to 0.7.1

Two fixes Haunt found while adopting 0.7.0.

| New in 0.7.1 | Replaces |
| --- | --- |
| `MenuChip(…).optionImage { kind in kind.symbol }`: each option in the menu shows its symbol, as `PickerRow` and `Dropdown` do, and an on chip with one value shows that value's symbol (unless the chip has its own `systemImage:`) | a hand-built `Menu` of `Label`s to get symbols on a filter's options |
| `.searchPrompt("Search places")` on `Dropdown` and `PickerRow`, and `OptionList(…, searchPrompt:)`: what the search field says in a long list; "Search" when not given | the field building its words from the title ("Search 12 place") |

Moving over: give each long list a `.searchPrompt` that names its things, and move symbols for a filter's options
onto `.optionImage`. Where Swift can't tell the option's type, name it: `.optionImage { (kind: Kind) in kind.symbol }`.

## Moving from 0.7.1 to 0.7.2

Five gaps Ledger found while adopting 0.7.0, made as general parts (Coinbox's category pickers and Stacks will want
the same).

| New in 0.7.2 | Replaces |
| --- | --- |
| `.optionColor { $0.color }` on `Dropdown`, `PickerRow`, `MultiPickerRow` and `MenuChip` (and `color:` on `OptionList`): a dot in the option's color, or its symbol tinted when it has `.optionImage` too. The chosen value shows it. `OptionMark(image:color:)` draws the same mark in a style of your own (`configuration.valueMark` / `.mark`) | a colour dot of the app's own beside a value-only dropdown (Ledger's label colour) |
| `MultiPickerRow("Labels", selection: $ids, options:, noneLabel: "None") { name }`: a row that picks several, "Bug +2" or a faint "None", the menu ticking and staying open, a long list ticking too. Takes `.optionImage`, `.optionColor`, `.searchable()`, `.searchPrompt`, `.keyHint`, `.menuFooter` | a `ListRow` holding a `MenuChip` forced `isActive: true` under `.plain` (Ledger's Labels) |
| `.menuFooter { SettingsLink { Text("Manage Labels…") } }` on `MenuChip`'s option initialisers, `Dropdown`, `PickerRow` and `MultiPickerRow`: items after the options (and after "Clear"), behind a divider; in a long list, a bar under it | the custom-menu `MenuChip` initialiser with hand-built `Toggle`s, kept only for the extra item |
| `PopoverRow("Due date", value: date.map(format), placeholder: "None", isPresented: $dueOpen) { DuePopover(…) }`: a picker row that opens the app's own popover (a sheet on iPhone). `.valueTint(ThemeColor.danger)`, `.valueImage(_:)`, `.keyHint("D")`; pass `isPresented` so the app's key opens it too | a `Button` wrapping a `ListRow` with a `.popover` (Ledger's Due date and Parent) |
| `ListRow(…).keyHint("L")`: the key cap after the title on the Mac, as `PickerRow` has | nothing; the cap was lost |
| A `Dropdown` or `MenuChip` in a `.rowsInList()` `Form` or `List` adds no 44 pt of its own on iPhone: the row is the target | tall Form rows (Ledger's Settings label list). Put `.rowsInList()` on the `Form` |

Two from Stacks, for a `SegmentedPill` at `.controlSize(.small)` in an iOS 26 toolbar:

| New in 0.7.2 | Replaces |
| --- | --- |
| At `.controlSize(.small)` the pill's segments are as wide as their labels, not the toolbar's width | `.fixedSize()` on the pill |
| `ControlToolbarItem(placement: .primaryAction) { pill }` in `.toolbar { }`: hides the toolbar's glass platter behind a control that draws its own track (iOS and macOS 26), a plain `ToolbarItem` before | `ToolbarItem { … }.sharedBackgroundVisibility(.hidden)` behind an `#available` check |

One from Coinbox:

| New in 0.7.2 | Replaces |
| --- | --- |
| `CheckBox("Lock", isOn: $locked, accessibilityLabel: "Lock Rent's default")`: the word drawn beside the box, and tapping or clicking it toggles the box; one control to VoiceOver, which reads `accessibilityLabel` when given, else the word | a `Button` of the app's own around the word next to `CheckBox(isOn:label:)` (Coinbox's payees) |

Not on watchOS: `MultiPickerRow`, `PopoverRow` and `ControlToolbarItem`. On the Mac a menu closes after each tick
(the system's menus do); the long list and iPhone menus stay open.

`OptionList` also takes `selection: Binding<Set<Value>>` for several, and `color:`. `MenuChipStyleConfiguration`
and `DropdownStyleConfiguration` gained `valueColor`; a style of your own that ignores it still builds.

Moving over (Ledger): Labels on the issue page → `MultiPickerRow` with `.optionColor` and `.menuFooter`; the Label
filter chip → `MenuChip(…, selection: set, options:)` with `.optionColor` and `.menuFooter`; Due date and Parent →
`PopoverRow` with `isPresented:` and `.keyHint`; the label colour `Dropdown` → `.optionColor`, dropping the own dot;
`.rowsInList()` on the Settings `Form`. Stacks: drop `.fixedSize()` on the layout pill and the `#available` branch;
use `ControlToolbarItem`.

## Moving from 0.7.2 to 0.7.3

Ledger's Settings label rows on iPhone (a text field, a small value-only dropdown and a delete button in a
`.rowsInList()` form) and its popover rows. Each was drawn before the fix with `scripts/form-probe`, a small iPhone
app that reads where a form's separators land and how a sheet is presented.

| New in 0.7.3 | Replaces |
| --- | --- |
| A `.valueOnly` dropdown or `.plain` menu chip in a `.rowsInList()` form is as tall as its text: the row matches the form's own (was 62 pt beside 52) | nothing; the rows were taller |
| `.separatorAtRowStart()` on a form row whose first item isn't text (a `TextField`, then a `Dropdown`): the separator starts at the row's start, not under the dropdown's value. A dropdown can't do this for the row it sits in | `.alignmentGuide(.listRowSeparatorLeading) { _ in 0 }` |
| `PopoverRow` on iPhone is a sheet, set explicitly: the row's title and Done over the content, a grabber, and a height fitted to the content (a due picker is about 210 pt, not full height; content taller than the screen gets the full sheet and scrolls). `.sheetDetents([.medium, .large])` chooses others, and wins over detents the content sets itself. The sheet opens at the medium height for its first layout and settles at the fitted one as the content is measured. An `OptionList` inside drops its own header. Mac and iPad keep the popover (SwiftUI's sheet in a narrow iPad split view) | content's own `.presentationCompactAdaptation`, which no longer applies |

`DropdownStyleConfiguration` and `MenuChipStyleConfiguration` gained `isInList` and `minHeight`; a style of your
own should use `.frame(minHeight: configuration.minHeight)` in place of `look.height`.

The extra faint line under the first label row is the system's, not Shared UI's. On iOS 27 a grouped `Form` can
draw a one-pixel line in the page's color across the first row of its second section, beside the normal separator.
`PROBE_SCHEME=dark PROBE_VARIANT=nosheet,nolist,nobg,notheme,nodropdown,notrash,noguide scripts/form-probe
ledgerSettings` draws it with no Shared UI in the form. Which row gets it depends on where the sections fall: drop
the Sync section and it moves to the first Status row. A row background, a background that bleeds past the row or a
hidden top separator doesn't cover it. A 44 pt `defaultMinListRowHeight` hides it in Ledger's form as it is today,
but it comes back when the sections move, so no app should rely on that.

Moving over (Ledger): `.separatorAtRowStart()` in place of the alignment guide on `LabelRow`. The due picker and
the Parent list need no change: on iPhone they now open in a fitted sheet with Done (the `close` closure still
closes it from the picker's own buttons). Keep `DuePopover`'s `.frame(width: 280)` and the Parent list's frame for
the Mac popover; the sheet centres them.

## Moving from 0.7.3 to 0.7.4

A build fix, no API change. `FlowLayout` (in Shared UI since 0.7.0) summed its rows in one expression that GitHub's
macOS runner can't type-check in time, so an app's CI failed to build Shared UI from 0.7.0 to 0.7.3 even though Xcode on
a Mac built it. The sums are now typed steps. Moving over: bump `from:` to 0.7.4 and update `Package.resolved`.

## Moving from 0.7.4 to 0.7.5

The gaps Tend, Sprig, Almanac, Cauldron and Practice found, all additive except the disclosure chevron:

- `.filterBarGutter(_:)`: the inset at each end of every `FilterBar` below, `Space.l` unless set. `0` for a bar on a
  screen that already pads its content. A style of your own reads it as `configuration.gutter`.
- `.filterBarStyle(.wrapping)`: every chip in view, wrapping onto more lines, instead of one row that scrolls. The
  trailing control ends the last line; the count and Clear sit under the chips, as in the themed style.
- `.dropdownStyle(.swatch)` (or `.swatch(size: 12)`, 18 pt by default): the value's color alone, as a swatch with
  the line color round it, tappable at 44 pt without taking that room. A value with only a symbol draws the symbol.
  VoiceOver still reads the dropdown's title and value.
- `ToggleRow(_:subtitle:isOn:leading:)`: a mark before the title, such as `OptionMark(image: nil, color: calendarColor)`.
- `PickerRow(…).compact()`: the title and value in the footnote size, for a setting that hangs under a main row. It
  keeps its tap target.
- The themed `DisclosureGroup` style and `CollapsibleSectionLabel` draw `chevron.down` while closed, turning up when
  open. A right chevron in a list reads as "opens a screen". `RowChevron` (a row that navigates) is unchanged.
- `.checkBoxStyle(_:)`: how every `CheckBox` and `CheckBoxMark` below draws its box. `.done` (or `.done(size:)`) is
  a to-do's square tick (`CheckCircle`'s size, done fill and tick, `Radius.small` corners);
  `ThemedCheckBoxStyle(fill:tick:size:cornerRadius:)` changes one part, and the default box is drawn as before; a `CheckBoxStyle` of your own draws anything. `CheckBoxMark(isOn:)` is the box alone, for a row
  whose own button toggles it. `CheckBox(…).fillsRow()` makes the whole row the tap target.
- `DisclosureSection(title, count:, isExpanded:) { rows }`: a `List` or `Form` section folded by a
  `CollapsibleSectionLabel` header, whose rows stay rows of their own (swipe actions, context menus, separators). A
  `DisclosureGroup` in a list puts all its content in one row; the themed style can't change that.
- `ColumnHeader`: `.width(_:)`, `.minWidth(_:)`, `.wraps()`, and an `AttributedString` title that keeps its styling.
- `SegmentedPill` with fewer than two or more than twelve options draws a `Dropdown` of them instead of asserting
  (still asserts on watchOS, which has no dropdown).
- A search field already exists: `SearchField("Filter by title", text: $query)`, drawn as a field, for a search inside
  a screen or card. For a whole screen's search in a `NavigationStack`, the system's `.searchable` is still right.

Already there, so no change (Forge):

- A quiet chip in a header is `.menuChipStyle(.plain)`; an app-wide chip look is a `MenuChipStyle` of its own set
  at the root, or the theme's `controls`.
- An item after the options with a divider before it is `.menuFooter { … }` on `MenuChip`, `Dropdown` and
  `PickerRow`.

Not in 0.7.5, and why:

- A run-time-column data table (Practice): a `Grid` table needs its own design and tests, and only Practice asks for
  it. Practice keeps its own until a second app needs one.
- A menu mixing a choice with an action under any label (Forge): `MenuChip`'s custom-menu init already takes any
  menu content; a shared shape for it waits for a second app.
- A wheel or duration picker (Forge): the system `Picker` with `.pickerStyle(.wheel)` already draws one, and the
  theme has nothing of its own to add.
- Per-option detail text and depth in `OptionList` (Grimoire): one app, and its review picker works. Next round.
- The Grimoire theme sets no `controls`: a theme choice, noted for when Grimoire adopts the new controls.

Moving over:

- Cauldron: delete `CheckMark` in `Shared/Theme.swift`; put `.checkBoxStyle(.done)` at the app's root and
  `CheckBoxMark(isOn: item.done)` where `CheckMark(done:)` was, inside the same buttons (the iPhone list row, the
  planner's prep row, the watch row, the Mac row). The Mac list's 20 pt box takes `.checkBoxStyle(.done(size: 20))`
  on that list.
  Supplements' "Not taking every day" becomes `DisclosureSection("Not taking every day", count:, isExpanded:
  $showOthers) { … }`. The filter bar takes `.filterBarGutter(0)` where the screen already pads it.
- Practice: the Markdown table header takes `ColumnHeader(try AttributedString(markdown: header))` with `.wraps()` and a width;
  a pill over run-time options needs no guard any more.
- Tend: on `PendingListView`, drop `.padding(.horizontal, -Space.l)` and put `.filterBarGutter(0)` on the bar.
- Sprig: delete the local `WrappingFilterBarStyle` in `ListFilters.swift` and use `.filterBarStyle(.wrapping)` with
  `.filterBarGutter(0)` on both bars (`ListFilters.swift` and `TopicsSheet.swift`): their callers already pad them, and
  the shared style pads `Space.l` at each end unless told not to.
- Almanac: delete the local `SwatchDropdownStyle` in `SettingsView.swift` and use
  `.dropdownStyle(.swatch(size: Self.swatchSize))`. The calendar switch becomes
  `ToggleRow(calendar.name, subtitle: calendar.account, isOn:) { OptionMark(image: nil, color: …) }`, which replaces
  the `Toggle` with a `Label` and the separate account caption. Coloring takes `.compact()`. Repeating Events'
  `.searchable` stays: it is a whole screen's search. The disclosure chevrons change with no code change.

## Moving from 0.7.5 to 0.7.6

`.checkBoxStyle(.done)` and `.done(size:)` now draw as Cauldron's design B and its old `CheckMark` did:

- An unticked box is its ring alone, with nothing behind it (0.7.5 filled it with the field color).
- Ticking it animates: the ring gives way to the done fill, and the tick fades in growing from three quarters, on
  `Motion.press`. Under Reduce Motion it is a short fade (`Motion.reduced`), as every Shared UI animation is.

`ThemedCheckBoxStyle` gains `emptyWhenOff:` for a style of the app's own. The default 18 pt box (a table's selection
column) is unchanged: on the field color, switched without animation.

Moving over (Cauldron): bump `from:` to 0.7.6. No code change.

## Moving from 0.7.6 to 0.7.7

Two options on `.done(…)` and `ThemedCheckBoxStyle`, both defaulting to the look before, so no app's box changes
unless it asks:

- `ring:` the unticked outline's color. `ThemeColor.line` by default. `ThemeColor.dim` reads at 3:1 or more against a
  card in every built-in theme (a test checks it); `line` reads at 1.21 to 1.63:1 in all of them, under the 3:1 a
  control's outline needs.
- `tickScale:` the tick's share of the box, half by default. Cauldron's design B draws 14 of 22.

Moving over (Cauldron): bump `from:` to 0.7.7 and give each of its six `.checkBoxStyle(.done…)` the two options:

- `iOS/CauldronApp.swift` and `Mac/CauldronMacApp.swift` (the roots), `Mac/MacShoppingView.swift`'s two popovers and
  `Watch/CauldronWatchApp.swift`: `.checkBoxStyle(.done(ring: ThemeColor.dim, tickScale: 14.0 / 22))`.
- The Mac list in `Mac/MacShoppingView.swift`:
  `.checkBoxStyle(.done(size: checkSize, ring: ThemeColor.dim, tickScale: 14.0 / 22))`. At 20 pt the tick is
  in proportion (12.7 pt), not design B's 14.

The default 18 pt `CheckBox` (a table's selection column) and `CheckCircle` still draw their unticked outline in
`line`, which is under 3:1 on a card in every theme. 0.7.9 makes `dim` the default for all of them.

## Moving from 0.7.7 to 0.7.8

Hecate's theme gains its extras: the Mac's look A (its Juice pick, drawn dark only), copied 1:1 from the drawing.
The grounds and lines are surfaces (`aWindow`, `aSidebar`, `aBubble`, `aInput`, `aTaskCard`, `aRule` and the like);
the greys and the four status colors (`aInk` down to `aMuted`, then `aWorking`, `aWaiting`, `aDone`, `aFailed`) are
text and reach 3:1 on a card in both appearances. Nothing else changes, so every other app can skip it.

Moving over (Hecate): bump `from:` to 0.7.8 and read look A's colors as `ThemeExtra("a…")`. (0.14.0 removes them; see
there.)

## Moving from 0.7.8 to 0.7.9

Every unticked tick box and to-do circle now draws its outline in `ThemeColor.dim`, not `line`: the default 18 pt
`CheckBox`, `.checkBoxStyle(.done)` and `.done(size:)`, `ThemedCheckBoxStyle`, and `CheckCircle` (so `CheckRow`).
`dim` reads at 3:1 or more against a card and against the field color in every built-in theme (a test checks both);
`line` read at 1.21 to 1.63:1 on a card, under the 3:1 a control's outline needs. The design reference's
`.check-circle` follows. Ticked boxes and circles look the same as before, and nothing else changes.

A box that should stay faint passes `ring: ThemeColor.line` to `.done(…)` or `ThemedCheckBoxStyle`. `CheckCircle`
takes no ring; a circle that must stay faint is drawn by the app.

Moving over:

- Cauldron: bump `from:` to 0.7.9. `ring: ThemeColor.dim` in `Shared/Theme.swift` is now the default and can go
  (`.done(size: size, tickScale: 14.0 / 22)`); it draws the same either way.
- Coinbox, Forge, Practice, Sprig: bump `from:` to 0.7.9. No code change; their unticked boxes and circles get the
  clearer outline.
- Every other app: take it on your next bump. Any app that draws a `CheckBox`, `CheckRow` or `CheckCircle` gets the
  clearer outline then.

## Moving from 0.7.9 to 0.8.0

Live reload for Mac apps: a new build installed while the app runs loads by itself, and the app comes back where
it was. Nobody quits an app to get a new build, and no running app's bundle is replaced from outside.

How it works:

- `scripts/install-mac-app <built.app> [<dest.app>]` installs a build. With the app running, it stages the build
  beside it as `.<Name>.app.staged` (copied under another name first, so the app never sees half a bundle). With none
  running, it installs at once. `LIVE_RELOAD_STAGE=1` always stages.
- `LiveReload.start()`, first in the app's `init()`, checks every five seconds for a whole build of the same bundle
  id. It reloads once nothing holds it (`.holdsLiveReload(_:)`, an edited document, a sheet or modal) and he isn't
  using the app: it is in the background, or the keyboard and mouse have been untouched for two minutes.
- The app quits normally. As it goes, it moves itself aside as `.<Name>.app.previous` and the staged build into its
  place (a failed move puts it back), and a small shell watcher reopens it once the process has gone. The watcher
  uses `open -g` when the app was in the background, so nothing comes in front of what he is doing.
- The new copy is healthy after eight seconds, and the previous copy goes. If the new copy isn't running by then, the
  watcher puts the previous copy back and opens it; a launch that finds a copy that never got healthy does the same.
  Logs: `.<Name>.app.watch.log` beside the app, and `log stream --predicate 'subsystem == "SharedUI"'`.
- What comes back:
  - The windows' frames: the reload keeps each one by its window identifier and puts it back.
  - Whatever the app keeps in `@AppStorage`: keep the selected screen and the open item there.
  - `@State` is lost. `@SceneStorage` comes back only where the system restores the scene; the reload asks it to,
    but the probe did not see it happen, so don't rely on it.
- A staged build also goes in when he quits the app himself, or at its next launch, before any window opens (the
  moves are unit-tested; the probe doesn't run these two paths).
- If the quit is turned down (a confirm dialog), the app keeps running and a later quit by hand is an ordinary one.
- It needs an app without the App Sandbox that can write to its install folder (Forge's is).
- The one gap: the app is moved aside and the new build moved in as two renames. A power cut between them leaves no
  app at the destination, with `.<Name>.app.previous` beside it.
- iPhone, iPad and Watch apps need nothing: installing a build there already replaces the app.

`scripts/live-reload-probe` checks all of this with a throwaway app installed in a temporary folder, its window off
screen and invisible, with no Dock icon. It checks a background reload with the frame and an `@AppStorage` pick kept,
a hold that waits, and a broken build rolled back by the watcher. The reload in front after two idle minutes, and the
sheet and edited-document holds, are checked by unit tests only.

Moving over (Forge first):

1. Bump `from:` to 0.8.0.
2. `App/Mac/ForgeMacApp.swift`, in `init()` right after `SharedTheme.appDefault = .forge`: `LiveReload.start()`.
3. `UI/Sources/ForgeUI/Views/MacRootView.swift`, on the `NavigationSplitView`:
   `.holdsLiveReload(routineHasUnsavedEdits || guideHasUnsavedEdits)`. The section is already in `@AppStorage`.
4. So the open workout, routine and day come back, move `selection` in `RoutinesView` and `GuidesView`, and
   `selectedDay` in `HistoryView`, from `@State` to `@AppStorage` (distinct keys; a `Date?` as a `Double?` time
   interval). Optional: without it a reload comes back on the right section with nothing open.
5. `scripts/build-mac.sh`, after the build, installs it (Release only, or as the app prefers):
   `build.noindex/SourcePackages/checkouts/shared-ui/scripts/install-mac-app "build.noindex/Build/Products/${1:-Debug}/Forge.app" /Applications/Forge.app`.
   Never `pkill` Forge or `rm` the installed app.
6. The first install with this still replaces a Forge that has no `LiveReload`. If Forge is running, the build is
   staged and waits: it goes in the next time he quits or opens Forge. Every install after that reloads by itself.

Other Mac apps, later:
- Coinbox, Practice, Tend, Almanac, Ledger, Stacks, Sprig, Haunt: the same steps.
- Hecate and Cauldron have their own reload (`AppUpdate`), which stages the same way. They can stay on it, or move to
  `LiveReload` by deleting it.
- Grimoire installs to `~/Applications`: pass that as the destination.

Cauldron's Mac screens are server web pages. A native reload already reloads them. When only the server changes, the
pages need a version to watch:
- The server answers `GET /api/version` with its build id (Next.js's `BUILD_ID`).
- The Mac `WebPage` polls it every 30 seconds while no form is being edited, and reloads, keeping its scroll, when
  the id changes.

That is Cauldron's own change; nothing in SharedUI.

## Moving from 0.8.0 to 0.8.1

New theme `SharedTheme.daily` for Daily, the host app of the article, word and poem of the day widgets. Nothing else
changed; other apps can skip it.

- Grounds and roles are Midnight Sun's, dark and light.
- Extras are the air plate: `plateInk` (0x33290F, the bronze tile Omen and Stacks use), `brass`, `bone`, `ember`,
  `plateMuted` and `lavender` (0xB8B4D8, air's second colour; Omen names the same value `moonsilver`). Each reads on
  `plateInk`, checked by the contrast tests.

In the app, `SharedTheme.appDefault = .daily` and `.sharedTheme(.daily)` at the root. In each widget, as Stacks does:

```swift
content
    .themeOnly(.daily)
    .containerBackground(for: .widget) { ThemeExtra("plateInk").view.themeOnly(.daily) }
```

`.themeOnly` on the content too, or its `ThemeExtra`s draw the missing-colour magenta. Not `.sharedTheme` on the
widget view: it would paint the screen ground over the plate. Text and marks use
`ThemeExtra("bone")`, `ThemeExtra("brass")` and so on. In the tinted and clear home-screen styles the system drops the
container background and tints the content itself; mark the parts that should take the tint (a title, a rule) with
SwiftUI's own `.widgetAccentable()`. SharedUI adds nothing for this.

## Moving from 0.8.1 to 0.9.0

Additive: a small logging helper, `AppLog`, in a new library product `SharedLog` (Foundation and `os` only, so an
app's Core package or CLI can use it without SwiftUI). `SharedUI` re-exports it, so UI code just uses it. Nothing
drawn changed. The same release brings the shared check (`templates/check`, see 4 above), which isn't part of the
package and goes into each app with `scripts/sync-check`.

### Logging (`AppLog`)

Three categories, the same in every app: `sync` (changes between devices or to a hub), `store` (the database and the
files beside it) and `network` (other requests). The subsystem is the bundle id, so
`log show --predicate 'subsystem == "<bundle id>"' --last 1h` reads one app's entries.

```swift
AppLog.store.failed("finishing workout", id: workout.id, error)   // finishing workout <id> failed: ForgeError.invalid
AppLog.sync.note("synced")
AppLog.sync.logger.info("pushed \(count, privacy: .public)")       // the Logger itself, for anything else
```

- Entries carry ids, counts and error kinds, never what someone typed or a server's text. `failed` and `note` take
  the action as a `StaticString`, so it can't carry user content, and the error as `AppLog.kind(error)`.
- `AppLog.kind` gives an enum error's type and case without its values (`APIError.server`), `URLError` its code, and
  any other error its type, domain and code. An error that should say more (an HTTP status) conforms to `LogKind`
  and returns its own `logKind`, still without text.
- A package that doesn't depend on SharedUI adds `.product(name: "SharedLog", package: "shared-ui")`.

What each app that wrote its own changes:

| App | Today | To move |
| --- | --- | --- |
| Forge | `ForgeLog` in `Core/Sources/ForgeCore/Log.swift` (sync, store, `kind`); 15 uses in 4 files (`AppModel`, `DraftStore`, the Watch model, the phone's Watch link) | Add `SharedLog` to `ForgeCore` in `Core/Package.swift`; delete `Log.swift`; `ForgeLog.` → `AppLog.`. `ForgeError`'s kinds come out the same with no conformance. Optional: `ForgeLog.store.error("saving … failed: \(ForgeLog.kind(error), …)")` → `AppLog.store.failed("saving …", error)` |
| Ledger | `Log` in `UI/Sources/LedgerUI/Log.swift` (sync, store, `kind` with GRDB and hub cases); 10 uses in 3 files | Delete `Log.swift`; `Log.` → `AppLog.` (SharedUI re-exports it). Keep the two richer kinds with conformances in LedgerUI: `extension SyncHTTPError: LogKind { "hub status \(code)" }` and `extension DatabaseError: @retroactive LogKind { "DatabaseError \(resultCode.rawValue)" }`. `LedgerError` needs none |
| Stacks | `Log` in `app/StacksKit/Sources/StacksKit/Log.swift` (sync, store, `kind` with `APIError`); 19 uses in 7 files | Add `SharedLog` to `StacksKit` in its `Package.swift`; delete `Log.swift`; `Log.` → `AppLog.`. `APIError: LogKind` keeps "server 503": `case .server(let status, _): "server \(status)"`, `.offline` → `"offline"`, `.decoding` → `"unreadable response"` |

Other apps: use `AppLog` where they log a failure, instead of `print` or a `Logger` of their own.

### The shared check

Every app's `scripts/check` is now `templates/check`, with the app's own steps in `scripts/check.conf`; the copied
`lint/shared-ui` folder is gone. SharedUI's lint runs from the package at the revision the app resolves, fetched once
into `~/Library/Caches/shared-ui`. SwiftLint runs `--strict`, and the check builds the app. CI jobs that build the app
in a job of their own run `scripts/check --no-build`.

## Moving from 0.9.0 to 0.10.0

Every Mac app installs the same way: `scripts/install-mac`, from `templates/install-mac`. It builds the app and runs
`install-mac-app` from the SharedUI revision the app pins. `install-mac-app` now:
- finds a running copy by its files (`lsof`), however its path was spelled, and never quits it or writes its bundle;
- the build is staged under a private name first;
- a staging that fails stops with the installed app untouched;
- it looks again right before a swap;
- another app at the destination is refused.

All of it, and what each app's `install-mac.conf` holds: [live-reload.md](live-reload.md).

Per app:
1. Bump to 0.10.0 (bump-only, `scripts/update-apps`).
2. Write `scripts/install-mac.conf` (`mac_build` and, if not `/Applications`, `DEST`).
3. `scripts/sync-install <app> --commit` from shared-ui.
4. Point the app's own install scripts and docs at `scripts/install-mac`, and delete any step that copies into
   `/Applications` or quits the app.

## Moving from 0.10.0 to 0.11.0

Every home-screen widget draws in one frame, `WidgetFrame`, so the widgets read as one family and each shows its
app's element: the plate in the element's ground, the brass frame, and the app's plate icon in a ring of the element's
colour beside the eyebrow, as Layout marks a widget.

Per widget:
1. Add the app's plate icon to the widget target's asset catalog as an image set (`Plate`), from the app icon's own
   artwork; the app icon itself can't be read as an image.
2. At the widget view's root: `WidgetFrame("Today", element: .earth, icon: Image("Plate"), size: .small) { … }`
   (`size: .medium` or `.large` for those families). For a medium widget whose content has headings of its own (columns, a card
   and its reading), `WidgetFrame(element:icon:size:)` puts the mark in a column instead of a title row.
3. Delete the widget's own `containerBackground`, its `PlateFrame` copy and its outer eyebrow: the frame draws them.
   Keep `.contentMarginsDisabled()` on the configuration and `SharedTheme.appDefault` in the bundle's `init()`.
4. Inside, draw with `Font.drawing(size:)`, `PlateInk.bone`, `.brass` and `.muted`, `WidgetEyebrow` for a heading
   inside the content. An app colour beyond those is a `ThemeExtra`, which reads `SharedTheme.appDefault` (or a
   `.themeOnly(.<app>)` inside the frame).
5. Tinted and clear home screens: the system removes the ground and frame, the ring and sign are marked to take the
   tint, and the icon is desaturated. Something the widget wants tinted too takes `.widgetAccentable()`. Look at it once
   on a tinted home screen: only the home screen draws the tint.

The element is a plain argument each widget passes: Layout assigns it per widget (no two widgets of one element on a
page), so it can differ from the element of the app's icon, and the mark still shows the app's own plate icon.
`PlateElement` holds each element's ground and colour.

## Moving from 0.11.0 to 0.12.0

Every theme's and plate's values moved out of Swift into look files: `looks/standard.json` is today's look, value for
value (`scripts/reskin --prove` checks it against what the Swift held and against every plate icon file). The API is
the same: `SharedTheme.ledger`, `PlateElement.ground`, `PlateInk.brass` still give today's values, so a bump changes
nothing on screen.

A look is a reskin of everything: `looks/winter.json` is the first (colder plates, silver line work, snow text, the
winter signs, vermilion kept as the one warm spark; earth keeps brass and cream). Its screens turn cold at the same
lightness: warm and grey grounds, cards, lines and text inks move to a snow-white or slate blue, while each app keeps its
accent and status colours; a theme already cold (Midnight Sun, Coinbox, Practice, Daily) stays as it is (the screens
rule ships in 0.13.0). Winter is for icons and widgets only, Forge included (see the README): an app's screens stay
in the standard look.
To follow the look:
1. First in the app's `init()` and in the widget bundle's `init()`, before `SharedTheme.appDefault`:
   `SharedLook.current = SharedLook(appGroup: "<the app group>")`.
2. Where the app switches it (a setting): `SharedLook.save(.winter, appGroup:)`, set `SharedLook.current`, and reload
   the widget timelines (`WidgetCenter.shared.reloadAllTimelines()`). The app's own screens follow on the next launch.

What follows the look: every theme (`SharedTheme.appDefault` is found again in the current look by name),
`WidgetFrame` (ground, frame, ring, sign, eyebrow), `PlateElement.ground` and `.ink`, `PlateInk`. `PlateInk.brass`,
`.bone` and `.muted` are the app theme's own plate extras, so they follow the app's element; a widget on another
element than its app's (Practice's fire and earth widgets) uses `PlateInk.bone(on: .fire)`. `.sharedLook(look)` draws
one view in another look (a preview, a settings screen showing both).

**No app icon in a widget.** `WidgetFrame` draws no mark: the element shows by the ground, the frame and the
element's sign, small on the frame's top hairline at the centre. The eyebrow is the first line and the content has the
rest of the plate at full width (the eyebrow row was the mark's 46 pt; it is now one line). Per widget:
1. `WidgetFrame("Today", element: .earth, icon: Image("Plate"), size: .small)` becomes
   `WidgetFrame("Today", element: .earth, size: .small)`; `WidgetFrame(element:icon:size:)` becomes
   `WidgetFrame(element:size:)`, and its content now has the whole plate, not the space beside a mark column. The
   `icon:` forms still compile, deprecated, and ignore the icon.
2. Give the freed room to the content: more rows or lines on small, full-width rows on medium.
3. The widget target's `Plate` image set is no longer used; remove it when convenient.
`ElementMark` stays for Layout's own catalogue, never inside a widget.

The lint has a new rule, `shared_ui_rgb_literal`: an `RGB(0x…)` or `RGB(hex: "#…")` in app code is a colour a reskin
can't reach. Move it into the app's theme (`looks/standard.json`, as an extra) or, if it is data, read it from the
data. `shared-ui-lint --web <folders>` does the same for hex colours in CSS and scripts (generated files, which say
"do not edit" in their first lines, are skipped; another is listed as `file | web-colors | reason`).

## Moving from 0.12.0 to 0.13.0

Only Hecate's theme changes; every other theme is value for value what 0.12.0 had (`scripts/reskin --prove`).

**Hecate** is dark only with its own palette: no `light` swatch, no system roles (its grounds and labels are its own
greys, not the platform's), new extras and an 11 pt text floor.
- Grounds and inks: background `#0b0e0d`, bar `#1b1d1e`, card `#111312`, field `#1c1e1d`, raised `#222524`, line
  `#242625`, text `#eeeeee`, dim `#929292`, faint `#777777`. Accent and status colours are as before.
- New extras: `working`, `waiting`, `rowText`, `hover` (white at 4%), `well`, `rule`, `lineStrong`, and the project
  colours `projectBlue`, `projectGreen`, `projectRust`, `projectPlum`, `projectOchre`, `projectTeal`, `projectRose`,
  `projectGrey`.
- The 31 `a…` extras (`aWorking`, `aWindow`…) stay in 0.13.0 with their dark values, so the bump draws no magenta.
  Move every use to a role or a new extra; 0.14.0 removes them.
- A system theme painted the platform's grounds; this one paints its own. `.listSurface()` now draws the background,
  and a `List`'s rows need `.listRowBackground(ThemeColor.card.view)`. `.sharedTheme(.hecate)` forces dark, so the
  `.preferredColorScheme(.dark)` calls go, except where only `.themeOnly(.hecate)` reaches (the `MenuBarExtra`):
  `.themeOnly` sets no colour scheme, for any theme, and keeps that.

**Text floor.** `SharedTheme.textFloor` (`"textFloor"` in a look file) is the smallest base size a text role takes.
Hecate's 11 lifts the Mac's 10 pt footnote, caption, fine, label, column header and small figures to 11; Dynamic Type
and `.sharedTextScale` still apply on top. Other themes have none, so their sizes don't change.

**Tints on extras.** `ThemeExtra("working").soft(.callout)` is an extra at a soft-fill strength, as
`ThemeColor.<role>.soft(_:)` is for a role. `SoftTint.edge` (35%) is the tinted outline around a soft fill; nothing
reads on it.

## Moving from 0.13.0 to 0.14.0

Hecate's 31 `a…` extras (`aWorking`, `aWindow`…) are gone; its theme is otherwise what 0.13.0 had. A name it still
read would draw magenta, so bump only once `ThemeExtra("a…")` appears nowhere in the app (Hecate has read none since
its 901f748). Every other theme is unchanged (`scripts/reskin --prove`).

## Moving from 0.14.0 to 0.14.1

A `FilterChip` keeps one size on and off. Its label still turns semibold when on, but the chip now always takes the
semibold label's width, so selecting a chip no longer pushes the chips after it along a `.filterBarStyle(.wrapping)`
bar. An off chip is a few points wider than before. No API changes; bump and look at any row whose chips sat right at
the edge of the space they have.

## Moving from 0.14.1 to 0.14.2

A new system theme, `.lore`, for Lore: the platform's grounds, lines and text with the vermilion of its plate icon
as the accent (dark `#E08A62` with `#2A1518` on it, light `#A8492A` with white). It is exactly what
`SharedTheme.system(name:dark:light:)` makes from those accents, so Lore can swap its own for `.sharedTheme(.lore)`
and drop the `RGB(0x…)` literals with nothing changing on screen. Every other theme is unchanged.

## Moving from 0.14.2 to 0.15.0

Early winter gives Forge its own screens. Forge draws on its ambient ground behind glass cards, so winter's `screens`
rule alone couldn't be seen there. In winter, Forge's grounds, bar, raised and line are slate blue at its own lightness
(OKLCH hue 250, chroma 0.035), the gradient is blue-black, the glow is ice blue (`#7aa8d8` at 9%, so the orange still
reads 4.5:1 on a card under it), and the glass is a cold white (`#eef5ff`); card and field are that glass over the
background, as Forge's always are. The orange accent stays the one warm spark. Text inks come from the `screens` rule.

New: `SharedTheme.Ambient.glowColor` (`"glowColor"` in a look file), the glow's colour where it isn't the accent, and
`Ambient.glow(accent:)`, the colour drawn. Every theme today leaves it unset and glows in its accent as before.

Forge: bump; nothing in code. Other apps: nothing changes (the standard look is unchanged).

## Moving from 0.15.0 to 0.15.1

Winter is for icons and widgets only, Forge included (his call, 2026-12-28), so 0.15.0's cold Forge screens are gone:
`looks/winter.json` is what 0.14.2 had, byte for byte. Forge draws its screens in the standard look whatever look is
picked. `SharedTheme.Ambient.glowColor` stays (unset everywhere, so every glow is its theme's accent).

New theme `.lantern` for Lantern, from its Juice pick (scheme B, "Obsidian & warm brass"): violet-black grounds and a
warm brass accent in dark, warm paper and a deep bronze in light, cards outlined in both. Four values moved from the
drawing for contrast: dark raised `#2A2431`, light accent `#84613C`, accentBright `#8F6C49`, warning `#AC500A`. Lantern
swaps `.sharedTheme(.midnightSun)` for `.sharedTheme(.lantern)`. New: `scripts/juice-theme`, which writes a mockup's
palette into a theme. Nothing changes on any other app's screens.

## Moving from 0.15.1 to 0.15.2

Nothing to change: bump and every screen looks as before. New, for apps with an iPhone plate icon:

- `LookIcons`: the look chosen for icons and widgets, kept in the shared app group `group.com.nicholai.looks`, and
  the name of each look's icon set (`AppIcon-<look>`).
- `.followsLookIcons(appGroup:)`: switches the iPhone app to the chosen look's icon each time it comes to the front
  (iOS shows its own notice once per switch). It does nothing on the Mac, whose icons switch from the look file.
- `SeasonIconsRow(appGroup:)`: a settings row that picks the look; every adopted app follows it the next time it opens.
- `scripts/deploy-apps`: builds the apps side by side and installs them on the iPhone and the Mac in one command.

Adopting takes the steps in [Season icons](#season-icons-iphone).
