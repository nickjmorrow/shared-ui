# SharedUI

A small SwiftUI package of design tokens and components for the Apple apps (iOS 18+, macOS 15+, Swift 6). It holds what the apps were each writing by hand, which [docs/survey.md](docs/survey.md) counts app by app: a palette of color roles with light and dark values, text roles on Dynamic Type, a spacing and radius scale, motion that respects Reduce Motion, and the few components that at least three apps repeat.

It is written for coding agents as much as people: [AGENTS.md](AGENTS.md) is the short rule set an agent follows when building UI in an app, and lint rules catch drift (color literals, fixed font sizes, literal corner radii) in the app's own check.

## What's in it

| | |
| --- | --- |
| `SharedTheme` | An app's look: `dark` and optional `light` `Swatch`es and a title design. Themes: `.midnightSun` (light and dark), `.forge`, `.coinbox`. All color values live in `Sources/SharedUI/Tokens/Themes.swift`. |
| `ThemeColor` | A color role resolved against the theme and appearance: `ThemeColor.text`, `.dim`, `.card`, `.accent`… |
| `.textRole(_:)` | Fonts by job: display, title, headline, body, secondary, footnote, caption, label, figure, figureLarge |
| `Space`, `Radius`, `Target` | Spacing scale, corner radii (with `Radius.nested(in:padding:)`), the 44 pt minimum |
| `Motion`, `.animate(_:value:)`, `.enters(from:)` | Durations and Reduce Motion fallbacks |
| `.buttonStyle(.primary / .secondary / .pressable)` | The main action, other actions, custom-drawn tappables |
| `Card`, `.cardSurface()` | Grouped content outside a list |
| `Chip` | Status and tags, soft or filled |
| `SectionLabel` | Small-capitals group label with an optional count |
| `EmptyState` | `ContentUnavailableView` in the theme |
| `.sharedTheme(_:)`, `.listSurface()`, `.screenSurface()` | Root look, themed lists and screens |
| `DisplayFormat` | "Today / Tomorrow / Yesterday / Nov 5", "3 min ago", "1h 5m", "a · b · c" |

Every component has a `#Preview`. Tests check every theme's contrast for each text-on-fill pair (WCAG 2), the formatting, and the token math.

## Adding it to an app

The package is local, next to the apps in `~/Projects`. In the app's UI package (`UI/Package.swift`):

```swift
dependencies: [.package(path: "../Core"), .package(path: "../../shared-ui")],
targets: [
    .target(name: "ForgeUI", dependencies: [.product(name: "ForgeCore", package: "Core"),
                                            .product(name: "SharedUI", package: "shared-ui")]),
]
```

An XcodeGen app without a UI package adds it under `packages:` in `project.yml` (`SharedUI: { path: ../../shared-ui }`) and lists `- package: SharedUI` in each target's dependencies.

Then, at the app's root view, `.sharedTheme(.forge)` (or the app's theme). Screens move over one at a time: see the trial on Forge's `trial/shared-ui` branch for one screen done end to end.

To enforce the rules, copy `custom_rules` from [lint/consumer.swiftlint.yml](lint/consumer.swiftlint.yml) into the app's `.swiftlint.yml`, scoped with `included:` to the screens already moved.

A local path dependency only builds where shared-ui sits beside the app, so an app's CI needs shared-ui checked out next to it (or the dependency switched to a git URL) before a migrated app is pushed.

## Working on it

```bash
scripts/check          # format, lint, the consumer lint rules against lint/fixtures, tests, an iOS simulator build
scripts/check --fast   # format and lint only
swiftformat .          # fix formatting
```

The format and lint setup is Forge's. Rules for adding a component are at the end of [AGENTS.md](AGENTS.md).

## Credits

The interface rules draw on poteto's agent skills in [poteto/noodle](https://github.com/poteto/noodle) (MIT), adapted from the web to SwiftUI: `interaction-design` (timing scale, interruptible motion, Reduce Motion as non-negotiable), `make-interfaces-feel-better` (concentric radii, scale on press at 0.96, tabular numbers, minimum hit areas, softer exits than entrances), `frontend-design` (commit to one cohesive palette with a sharp accent; that skill is Apache 2.0 per its own LICENSE.txt) and `quality` (prove it works: tests for logic, a check script that must pass). No code was copied from them.

The Midnight Sun values come from `dotfiles/themes/midnight-sun/palette.json` and Grimoire's light theme; the Forge and Coinbox values from each app's `Theme.swift`.
