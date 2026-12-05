# SharedUI

A small SwiftUI package of design tokens and components for the Apple apps (iOS 18+, macOS 15+, Swift 6). It holds what the apps were each writing by hand, which [docs/survey.md](docs/survey.md) counts app by app: a palette of color roles with light and dark values, text roles on Dynamic Type, a spacing and radius scale, motion that respects Reduce Motion, and the few components that at least three apps repeat.

It is written for coding agents as much as people: [AGENTS.md](AGENTS.md) is the short rule set an agent follows when building UI in an app, and lint rules catch drift in the app's own check: color literals, fixed font sizes, literal corner radii, outdated SwiftUI calls, and checks switched off with a suppression comment. Each lint message names the replacement.

## What's in it

| | |
| --- | --- |
| `SharedTheme` | An app's look: `dark` and optional `light` `Swatch`es, a title design and a figure design. Themes: `.midnightSun`, `.forge`, `.coinbox`, `.ledger`, `.grimoire`, `.practice`, `.almanac`, `.omen`, `.sprig`, `.cauldron`, `.stacks`; five have light and dark. All color values live in `Sources/SharedUI/Tokens/Themes.swift`. |
| `ThemeColor` | A color role resolved against the theme and appearance: `ThemeColor.text`, `.dim`, `.card`, `.accent`, `.warning`… |
| `ThemeExtra` | One of a theme's own colors beyond the roles (`extras`): a kind tint, a highlight, a chart stop |
| `theme.color(_:)`, `RGB.platformColor` | A role as a plain `Color`, for an app's old `Theme` enum while it moves over; the value for AppKit and UIKit text |
| `.textRole(_:)` | Fonts by job: display, title, headline, body, secondary, footnote, caption, columnHeader, label, figureSmall, figure, figureMedium, figureLarge |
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

[docs/adopting.md](docs/adopting.md) is the full recipe. In short:

1. Depend on a tagged release: `.package(url: "https://github.com/nickjmorrow/shared-ui", from: "0.4.0")`, or `packages:` in an XcodeGen `project.yml`.
2. Set `.sharedTheme(.<app>)` on the root view.
3. Make the app's old `Theme` enum pass through to the shared values (`SharedTheme.<app>.color(.background)`), so every screen draws from SharedUI at once with nothing changing on screen.
4. Copy the lint rules and checker into the app with `lint/sync <app folder>`, and run `lint/shared-ui/shared-ui-lint <UI folders>` from the app's `scripts/check`. It applies [the rules](lint/consumer.swiftlint.yml) and fails on suppressions not listed in the app's `lint/suppressions.allow`. The copy carries a hash, so a rule weakened inside an app fails that app's check.
5. Replace what the rules flag, then swap in the shared components, one screen at a time.

To release, tag `main` (`git tag -a 0.4.0 -m …`), push the tag, then in each app bump `from:`, update `Package.resolved` and run `lint/sync` again.

## Working on it

```bash
scripts/check          # format, lint, the consumer lint rules and suppression check against lint/fixtures, tests, an iOS simulator build
scripts/check --fast   # everything before the tests
swiftformat .          # fix formatting
```

The format and lint setup is Forge's. Rules for adding a component are at the end of [AGENTS.md](AGENTS.md).

## Credits

The interface rules draw on poteto's agent skills in [poteto/noodle](https://github.com/poteto/noodle) (MIT), adapted from the web to SwiftUI: `interaction-design` (timing scale, interruptible motion, Reduce Motion as non-negotiable), `make-interfaces-feel-better` (concentric radii, scale on press at 0.96, tabular numbers, minimum hit areas, softer exits than entrances), `frontend-design` (commit to one cohesive palette with a sharp accent; that skill is Apache 2.0 per its own LICENSE.txt) and `quality` (prove it works: tests for logic, a check script that must pass). No code was copied from them.

The Midnight Sun values come from `dotfiles/themes/midnight-sun/palette.json` and Grimoire's light theme; the other themes' values from each app's own `Theme` or `Palette` file. The outdated-call rules follow Paul Hudson's [What to fix in AI-generated Swift code](https://www.hackingwithswift.com/articles/281/what-to-fix-in-ai-generated-swift-code).
