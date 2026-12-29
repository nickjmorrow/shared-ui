# SharedUI

A small SwiftUI package of design tokens and components for the Apple apps (iOS 18+, macOS 15+, watchOS 11+, Swift 6). It holds what the apps were each writing by hand, which [docs/survey.md](docs/survey.md) counts app by app: a palette of color roles with light and dark values, text roles on Dynamic Type, a spacing and radius scale, motion that respects Reduce Motion, and the few components that at least three apps repeat.

It is written for coding agents as much as people: [AGENTS.md](AGENTS.md) is the short rule set an agent follows when building UI in an app, and lint rules catch drift in the app's own check: color literals, named colors used as styles, fixed font sizes, literal corner radii, outdated SwiftUI calls, and checks switched off with a suppression comment. Each lint message names the replacement.

**Redesigning an app with Juice?** Start at [docs/juice.md](docs/juice.md#start-here-an-app-chat-redesigning-its-app).

## What's in it

| | |
| --- | --- |
| `SharedTheme` | An app's look: `dark` and optional `light` `Swatch`es, a title design or named title face, and a figure design. Themes: `.midnightSun`, `.forge`, `.coinbox`, `.ledger`, `.grimoire`, `.practice`, `.almanac`, `.omen`, `.sprig`, `.tend`, `.haunt`, `.cauldron`, `.stacks`, `.hecate`, `.daily`, `.lore`, `.lantern`; eleven have light and dark. All color values live in the look files: `looks/standard.json` is today's look (see Reskinning, below). |
| `SharedTheme.system(name:dark:light:)` | A theme for an app that keeps the system look: grounds, separators and labels are the platform's semantic colors (they follow Increase Contrast), the app supplies its accent. `.sprig`, `.tend` and `.haunt` are built on it |
| `ThemeColor` | A color role resolved against the theme and appearance: `ThemeColor.text`, `.dim`, `.card`, `.accent`, `.warning`… |
| `ThemeExtra` | One of a theme's own colors beyond the roles (`extras`): a kind tint, a highlight, a chart stop, a widget plate (`plateInk`, `brass`, `bone`…); an extra can be see-through |
| `ThemeOverlay` | The see-through fills: `.selection`, `.scrim`, `.shadow`, `.lift` |
| `ThemeColor.<role>.soft(_:)`, `ThemeExtra.soft(_:)`, `SoftTint` | A role or an extra as a soft fill behind its own text: callout 12%, chip 16%, mark 18%; `.edge` (35%) for the tinted outline around one |
| `SharedTheme.textFloor` | The smallest base size a text role takes under a theme (Hecate: 11, lifting the Mac's 10 pt roles); nil for the others |
| `theme.color(_:)`, `RGB.platformColor` | A role as a plain `Color`, for APIs that take one and for an app's old `Theme` enum while it moves over; the value for AppKit and UIKit text |
| `RGB(hex:)`, `RGB.color`, `RGB.ink`, `RGB.readable(on:toward:)` | A stored, user-picked color from its hex text (`#RGB`, `#RRGGBB`, with an optional alpha that is dropped); black or white, whichever reads on it; a color nudged toward an ink until it reads |
| `SharedTheme.appDefault` | The theme drawn wherever no `.sharedTheme` reaches (a widget's container background, a new window); set once at launch |
| `SharedTheme.Glass`, `.Ambient` | A theme's glass cards (see-through tint, hairline, larger corners; opaque under Reduce Transparency) and its screen ground (gradient and accent glow): Forge's Studio Glass |
| `Swatch.softInk(_:)` | A role's color as text on its own soft tint, darkened or lightened just enough to read at 4.5:1: what soft chips draw |
| `theme.contrastProblems()` | The contrast check the tests run, for a theme an app builds at run time |
| `.textRole(_:)` | Fonts by job: display, title, titleSmall, headline, body, callout, secondary, footnote, caption, columnHeader, fine, label, and figures from figureSmall to figureHero |
| `.titleFace(_:)`, `.sharedTextDensity(_:)`, `.sharedTextScale(_:)`, `Font.drawing(size:)` | The theme's title face at any text style; the Mac's sizes everywhere for dense chrome; an app's own text zoom; a fixed size for a drawing scaled as a whole |
| `Space`, `Radius`, `Target` | Spacing scale, corner radii from 2 to the widget's 22 (with `Radius.nested(in:padding:)`), the 44 pt minimum |
| `Motion`, `.animate(_:value:)`, `.enters(from:)` | Durations and Reduce Motion fallbacks |
| `.buttonStyle(.primary / .secondary / .pressable)` | The main action, other actions, custom-drawn tappables; a disabled look, and a 28 pt size on the Mac with `.controlSize(.small)` |
| `Card`, `.cardSurface()`, `.cardSurface(.compact / .rows / .roomy)` | Grouped content outside a list; a tighter card for Mac lists; a group of rows; a reading surface with 24 pt of room |
| `.editHighlight(isEditing:isHovered:)` | A row edited in place: the field color when hovered, plus an accent outline and soft ring while editing |
| `.onProminentButton()` | The label of a system `.borderedProminent` button in the theme's on-accent color |
| `Chip` | Status and tags, soft or filled, regular or large, in a tone or a stored color, or a symbol alone |
| `StatTile`, `StatTileRow` | A summary number over its name on a field-colored tile; two to four in a row, a column at accessibility sizes |
| `IconTile` | A row's symbol on a small square tinted with its tone or a stored color |
| `SegmentedPill` | Two to five choices in a capsule, the chosen one under a thumb that slides on `Motion.standard` |
| `Scrubber`, `ScrubberPreview`, `ProgressLine` | A progress bar you drag, with a floating preview while dragging and a VoiceOver step; a 2 to 4 pt read-so-far line |
| `UndoToast` | A raised floating capsule with one action and an optional X: undo, "Back to page 40" |
| `FilterChip` | A filter or choice you tap on and off: solid or soft, capsule or rounded, with a count or a trailing symbol, or tinted with a theme extra; wraps at accessibility sizes |
| `WidgetFrame`, `WidgetPreview` | A home-screen widget on its element's plate: the ground, the brass frame, the element's sign on the frame's top line, the eyebrow, and the content at full width (no app icon in a widget); small, medium and large (`WidgetPlateSize`); tinted and clear home screens |
| `PlateElement`, `PlateInk`, `WidgetEyebrow` | The four elements' grounds, colours and signs; the plate's brass, bone and muted ink; a plate's small-capitals heading |
| `SharedLook`, `ElementSign` | A look: every theme and the plates, from one file in `looks/`; chosen per app at launch (`SharedLook.current`, from the app group so widgets follow); an element's sign as the look draws it (SF Symbols, or the winter forms: ember, sprig, snowflake, ice crystal) |
| `SectionLabel` | Small-capitals group label with an optional count |
| `EmptyState` | `ContentUnavailableView` in the theme |
| `.sharedTheme(_:)`, `.themeOnly(_:)`, `.listSurface()`, `.screenSurface()` | Root look; the theme without a painted ground (widgets, toolbars); themed lists and screens |
| `.bottomBarSurface()` | The ground under a button on the bottom edge: the bar color, or a fade into a glass theme's ground |
| `ThemeColor.accent.onField` | A role as text on the field color; in a glass theme nudged until it reads there (secondary buttons use it) |
| `DisplayFormat` | "Today / Tomorrow / Yesterday / Nov 5" (or "Wed, Nov 5"), "3 min ago", "1h 5m", "a · b · c" |

Every component has a `#Preview`. Tests check every theme's contrast for each text-on-fill pair (WCAG 2), the formatting and the token math, and lay out the components for real (tap areas, button heights, the stat row turning into a column at accessibility sizes). They run on macOS and, in CI and with `scripts/check --ios`, on an iOS simulator.

## Reskinning

Every colour, font and plate value of every app is in one look file: `looks/standard.json` is today's. A new look is
another file that names a base (`"extends": "standard"`) and sets only what changes: a colour swap across everything
(`recolor`), the plates (element grounds and colours, line and text inks, accent, signs), every app's neutrals turned to
one hue at the same lightness (`screens`), any theme's values, and how the plate icons are drawn. [looks/winter.json](looks/winter.json) is the first.

```sh
scripts/reskin winter          # resolve the looks, redraw every plate icon in winter, list what changed
scripts/reskin winter --steps  # the device steps still needed (widgets, app icons, Mac icons; --bookmarks adds the iPhone bookmarks)
scripts/reskin standard        # back
scripts/reskin --prove         # the standard look equals 0.11.0's values (looks/baseline) and gives back today's icon files, byte for byte
```

`scripts/reskin` resolves each look into `Sources/SharedUI/Resources/Looks` (what the apps read; `scripts/check` fails
if one is stale) and hands its plates to the plate icon generator in the dotfiles repo (`themes/midnight-sun`,
`plates.py look`), whose output goes into that repo's git-ignored `looks/<id>/`. It changes nothing on a device. An
app follows a look without a rebuild: `SharedLook.current = SharedLook(appGroup:)` in its app and widget `init()`.
The consumer lint keeps colours from creeping back into apps: `shared_ui_color_literal`, `shared_ui_named_color` and
`shared_ui_rgb_literal` in Swift, `--web` for CSS and scripts.

**Winter is for icons and widgets only, Forge included** (his decisions, 2026-12-13 and 2026-12-28). The winter
colours go on the plate icons (app icons, Mac icons, iPhone bookmark images) and on widgets. No app's screens use them:
an app draws its screens in the standard look whatever look is picked, and Forge has no winter screen colours (0.15.0
had some; 0.15.1 took them out).

## Adding it to an app

[docs/adopting.md](docs/adopting.md) is the full recipe. In short:

1. Depend on a tagged release: `.package(url: "https://github.com/nickjmorrow/shared-ui", from: "0.15.1")`, or `packages:` in an XcodeGen `project.yml`.
2. Set `.sharedTheme(.<app>)` on the root view.
3. Make the app's old `Theme` enum pass through to the shared values (`SharedTheme.<app>.color(.background)`), so every screen draws from SharedUI at once with nothing changing on screen.
4. Put in the shared check with `scripts/sync-check <app>` (or `scripts/adopt`): the app's `scripts/check` is [templates/check](templates/check), and its own steps go in `scripts/check.conf`. It runs format, SwiftLint `--strict`, SharedUI's lint rules from the package at the pinned revision ([the rules](lint/consumer.swiftlint.yml); suppressions must be listed in the app's `lint/suppressions.allow`, which can also leave a file out with `file | exclude | reason`), the tests, then builds the app.
5. A Mac app installs only with `scripts/install-mac` (`scripts/sync-install <app>`): a running copy is never quit or written. See [docs/live-reload.md](docs/live-reload.md).
6. Replace what the rules flag, then swap in the shared components, one screen at a time.

Apps stay current with `scripts/app-versions` (which version each app is on), `scripts/update-apps` (move apps to the newest tag and run their checks) and `scripts/adopt` (a new app's first step); `scripts/deploy-apps` builds every app's iPhone and Mac versions side by side and installs them in one go, and season icons switch on the iPhone with no reinstall ([Season icons](docs/adopting.md#season-icons-iphone)): see [Keeping apps current](docs/adopting.md#keeping-apps-current). To release, push to `main`, then run `scripts/release <version>`: it tags only when GitHub CI passed on that exact commit and two apps build against it, at most once a day (see [AGENTS.md](AGENTS.md#releasing)). Then `scripts/update-apps --commit` moves each app in a bump-only commit. What each app can drop on the way from 0.4.0 to 0.5.0, from 0.5.0 to 0.5.1, from 0.5.1 to 0.5.2, from 0.5.2 to 0.5.3, from 0.5.3 to 0.5.4, from 0.5.4 to 0.5.5, from 0.5.5 to 0.5.6, from 0.5.6 to 0.5.7, from 0.5.7 to 0.5.8, from 0.5.8 to 0.5.9, from 0.5.9 to 0.5.10, from 0.5.10 to 0.5.11, from 0.5.11 to 0.5.12, from 0.5.12 to 0.5.13, from 0.5.13 to 0.5.14, from 0.5.14 to 0.5.15, from 0.5.15 to 0.5.16, from 0.5.16 to 0.5.17, from 0.5.17 to 0.5.18, from 0.5.18 to 0.5.19, from 0.5.19 to 0.5.20, from 0.5.20 to 0.6.0 (the component overhaul), from 0.6.0 to 0.6.1, from 0.6.1 to 0.6.2, from 0.6.2 to 0.6.3, from 0.6.3 to 0.6.4, from 0.6.4 to 0.6.5, from 0.6.5 to 0.6.6, from 0.6.6 to 0.6.7, from 0.6.7 to 0.6.8, from 0.6.8 to 0.6.9, from 0.6.9 to 0.6.10, from 0.6.10 to 0.7.0 (dropdowns, filters and table controls), from 0.7.0 to 0.7.1, from 0.7.1 to 0.7.2, from 0.7.2 to 0.7.3, from 0.7.3 to 0.7.4, from 0.7.4 to 0.7.5, from 0.7.5 to 0.7.6, from 0.7.6 to 0.7.7, from 0.7.7 to 0.7.8, from 0.7.8 to 0.7.9, from 0.7.9 to 0.8.0 (live reload for Mac apps), from 0.8.0 to 0.8.1 (the Daily theme), and from 0.8.1 to 0.9.0 (AppLog and the shared check), is at the end of [docs/adopting.md](docs/adopting.md). A redesign from a design tool starts from the generated reference in [docs/reference](docs/reference): see [docs/juice.md](docs/juice.md).

## Working on it

```bash
scripts/check          # format, lint, the consumer lint rules and suppression check against lint/fixtures, tests, iOS and watchOS simulator builds
scripts/check --ios    # the same, plus the tests on an iOS simulator of its own (headless), as CI runs them
scripts/check --fast   # everything before the tests
swiftformat .          # fix formatting
```

The format and lint setup is Forge's. Rules for adding a component are at the end of [AGENTS.md](AGENTS.md).

## Credits

The interface rules draw on poteto's agent skills in [poteto/noodle](https://github.com/poteto/noodle) (MIT), adapted from the web to SwiftUI: `interaction-design` (timing scale, interruptible motion, Reduce Motion as non-negotiable), `make-interfaces-feel-better` (concentric radii, scale on press at 0.96, tabular numbers, minimum hit areas, softer exits than entrances), `frontend-design` (commit to one cohesive palette with a sharp accent; that skill is Apache 2.0 per its own LICENSE.txt) and `quality` (prove it works: tests for logic, a check script that must pass). No code was copied from them.

The Midnight Sun values come from `dotfiles/themes/midnight-sun/palette.json` and Grimoire's light theme; the other themes' values from each app's own `Theme` or `Palette` file. The outdated-call rules follow Paul Hudson's [What to fix in AI-generated Swift code](https://www.hackingwithswift.com/articles/281/what-to-fix-in-ai-generated-swift-code).

The package carries two fonts, [Libre Caslon Display](https://github.com/impallari/Libre-Caslon-Display) by Pablo Impallari and [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans) by Tokotype (SemiBold and Bold, with web copies in `docs/reference/fonts`), both under the SIL Open Font License 1.1 (each licence is beside its files in `Sources/SharedUI/Resources/Fonts`); the repository's own licence does not cover them.
