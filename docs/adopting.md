# Moving an app onto SharedUI

The recipe an agent follows to move one app over. Steps 1 to 5 change nothing on screen and land together; steps 6 and 7 change how things look or read, so they go one screen at a time with a before and after screenshot.

Read [AGENTS.md](../AGENTS.md) first. Run the app's `scripts/check` after every step.

## The themes

| App | Theme | Appearances | The app's own colors (`extras`) |
| --- | --- | --- | --- |
| Forge | `.forge` | dark | |
| Coinbox | `.coinbox` | dark | |
| Ledger | `.ledger` | dark | |
| Grimoire | `.grimoire` | dark, light | `tag`, `code`, `codeBackground` |
| Practice | `.practice` | dark, light | `coral`, `moss`, `sand`, `dusk` |
| Almanac | `.almanac` | dark | |
| Omen | `.omen` | dark | `aqua`, `gold`, `orchid`, `plateInk`, `brass`, `bone`, `plateMuted`, `ember`, `moonsilver`, `verdigris` |
| Sprig | `.sprig` | dark, light | |
| Cauldron | `.cauldron` | dark | |
| Stacks | `.stacks` (Night in dark, Paper in light) | dark, light | `highlightYellow`, `highlightBlue`, `highlightGreen`, `highlightPink`, `highlightPurple`, `marigold` |

`.midnightSun` is the default and Stacks' third reader theme. Each theme's doc comment in `Sources/SharedUI/Tokens/Themes.swift` says which role holds which of the app's old names and which values are new.

## 1. Add the dependency

In the app's UI package:

```swift
dependencies: [.package(url: "https://github.com/nickjmorrow/shared-ui", from: "0.4.0")],
targets: [
    .target(name: "AppUI", dependencies: [.product(name: "SharedUI", package: "shared-ui")]),
]
```

An XcodeGen app with no UI package adds it in `project.yml`:

```yaml
packages:
  SharedUI: { url: https://github.com/nickjmorrow/shared-ui, from: 0.4.0 }
targets:
  App:
    dependencies:
      - package: SharedUI
```

Commit the updated `Package.resolved`.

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

## 4. Turn on the lint rules for the whole app

From a shared-ui checkout at the version the app depends on:

```bash
~/Projects/shared-ui/lint/sync ~/Projects/practice
```

That writes `lint/shared-ui/` (the rules, the checker, a `VERSION` with a hash) and an empty `lint/suppressions.allow` in the app. Commit them. Never edit `lint/shared-ui/`: the checker fails when its files don't match the hash. Run `lint/sync` again after moving the app to a newer SharedUI.

In the app's `scripts/check`, after the app's own SwiftLint step and before the `--fast` exit:

```sh
step "SharedUI lint rules and suppressions"
lint/shared-ui/shared-ui-lint apple/UI/Sources apple/App
```

The paths are the folders the rules cover; test code is skipped. Give the whole app. If that is more findings than one change can fix, give the folders or files already clean and widen the list as screens are fixed; the goal is the whole app.

Forge, Coinbox and Ledger copied an older set of rules into `.swiftlint.yml` under `custom_rules`, scoped with `included:`. Delete that block there; `shared-ui-lint` replaces it.

The app's own `.swiftlint.yml` must leave the vendored copy alone: add `lint/shared-ui` to its `excluded:`, and `--exclude lint/shared-ui` to `.swiftformat`.

## 5. Suppressions

The same command fails on any `swiftlint:disable` or `swiftformat:disable` in non-test app code that isn't listed in `lint/suppressions.allow`, and on any listed line that is no longer in the code. For each one the app already has, fix the code if you can. If the check is wrong there, list it:

```
apple/UI/Sources/PracticeUI/NoteText.swift | swiftlint:disable:next force_try | a constant pattern cannot fail
```

The format is `file | directive | reason`, with the file relative to the app's root. A reason is required. One line covers every identical directive in that file.

## 6. Replace what the rules flag

Each lint message names the replacement. In short:

| Flagged | Use |
| --- | --- |
| `Color(red:…)`, `Color(hex:…)`, `#colorLiteral` | `ThemeColor.<role>`, or `ThemeExtra("name")` for one of the app's own colors |
| `.font(.system(size: 13))` | `.textRole(.secondary)` or a text style; `.custom(name, size:, relativeTo:)` for a custom font |
| `cornerRadius: 12` | `Radius.card`, with `style: .continuous` |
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

- `lint/shared-ui/shared-ui-lint` covers every folder of app UI code and passes.
- The app has no color values, fixed font sizes or literal radii of its own.
- `lint/suppressions.allow` holds only entries with a real reason.
- The app's `CLAUDE.md` tells agents to read SharedUI's AGENTS.md before writing UI.

## Values that differ from the apps' originals

Changed so the theme passes the contrast tests (body text 7:1, secondary text and accent 4.5:1, decoration 3:1):

| Theme | Role | App's value | Theme's value | Why |
| --- | --- | --- | --- | --- |
| Sprig dark | dim | system secondary label (about `#8D8D93` on black) | `#939399` | 4.5:1 on a field |
| Sprig dark | faint | 50% gray at 75% (about `#606060`) | `#696969` | 3:1 on a card |
| Sprig light | dim | system secondary label (about `#8A8A8E` on white) | `#6B6B6E` | 4.5:1; the system's value is 3.4:1 on white |
| Sprig light | faint | 50% gray at 75% (about `#9F9F9F`) | `#8A8A8A` | 3:1 on a card |
| Sprig light | record (star) | `#B07A00` | `#916600` | 4.5:1 on a card; the app only needed 3:1 for an outline |
| Sprig light | done | system green `#248A3D` | `#207E39` | 4.5:1 on a card |
| Stacks Night | dim | `#8C7655` | `#927F5E` | 4.5:1 on a field |
| Stacks Night | faint | `#5E4E38` | `#6D5E4C` | 3:1 on a card |
| Stacks Paper | dim | `#6F6A60` | `#656056` | 4.5:1 on a field |
| Stacks Paper | faint | `#9A9385` | `#8B8478` | 3:1 on a card |
| Stacks Paper | accent | `#B8860B` | `#7C5C0B` | 4.5:1 as text on a card and under white text; this one is visible |
| Almanac | dim | text at 62% opacity | `#9A9790` | the same blend on the ink ground, as a solid |

Changed by turning a system color into a fixed value: every Sprig ground, line and label. They match the system's standard values, but no longer follow Increase Contrast.

New, because the app had no value for the role (so nothing on screen changes until a screen uses it):

- Almanac: bar, field, raised, faint, accentBright, done, danger, warning, info.
- Omen: bar, card, field, raised, faint, accentBright, danger, info.
- Cauldron: bar, field, faint, accentBright, done, warning, info.
- Stacks: bar and field in Night, accentBright, done, warning, info in both.
- Practice: accentBright; raised is the field value.
- Sprig: raised, accentBright, and the status colors (the system's green, red, orange and blue).
- Grimoire: none; it is Midnight Sun with Grimoire's panel, border and warning values.
