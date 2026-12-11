# UI survey: what the Apple apps repeat

Read-only survey of the SwiftUI code in forge, grimoire, ledger, coinbox, tend, omen, sprig, stacks (app/), cauldron (apple/), practice (apple/) and almanac, taken 2026-11-29 from each repo's working copy. Counts are `grep` hits in each app's UI and app sources, with `.build`, `build*`, `*.noindex` and `.claude/worktrees` excluded. A count says where a pattern lives, not how good it is.

Paths below are relative to `~/Projects`.

## Summary

| Pattern | Apps that have it | Notes |
| --- | --- | --- |
| A hand-written `Theme` / `Palette` enum | 11 of 11 | Every app defines its own. Names differ, roles mostly don't. |
| A private `Color(hex:)` / `init(rgb:)` / `init(light:dark:)` helper | 9 | forge, ledger, coinbox, sprig, stacks, practice, almanac, omen (`RGB(hex:)`), grimoire (`HexColor.rgba`). cauldron writes `Color(red:green:blue:)` literals instead. |
| Hard-coded font sizes (`.font(.system(size:))`) | 8 | grimoire 50, almanac 62, practice 34, sprig 6, omen 5, stacks 2, coinbox 1, cauldron 1. These ignore Dynamic Type. |
| `RoundedRectangle(cornerRadius: <literal>)` | 10 | Radii seen: 3, 4, 6, 8, 10, 12, 14, 16, 20. No shared scale. |
| `List`/`Form` with the system background hidden and the theme ground behind it | 9 | `themedList()` in forge and coinbox; `scrollContentBackground(.hidden)` by hand elsewhere. |
| Pills, chips and tags drawn on a `Capsule` | 10 | `Pill` (coinbox, stacks), `StatusChip` (stacks), `LabelChip` (ledger), `MealTag` (cauldron), `KindTag` (tend), `SyncBadge` (grimoire), plus inline capsules in practice, sprig, almanac, forge. |
| Card container (padded rounded fill on the card color) | 5+ | `Card` (coinbox), `.card()` (practice), `ExerciseCard`/`CalendarCard` (forge), `PreviewCard` (almanac), `ShareCard` (sprig). |
| Primary button | 7 | Custom `AccentButtonStyle`/`QuietButtonStyle` in forge and coinbox; `.borderedProminent` in coinbox, tend, sprig, stacks, practice, almanac. |
| Empty state | 7 | `ContentUnavailableView` in forge, coinbox, tend, sprig, stacks, practice; `EmptyState` text in ledger. |
| Small-caps section label | 5 | `caps()` (ledger), `SectionHeading` (tend), `.textCase(.uppercase)` + `tracking` in grimoire, practice, almanac. |
| "Today / Tomorrow / Yesterday" day labels | 5 | grimoire, ledger (`Format.due`), coinbox, practice, almanac. |
| "3 min ago" relative time | 5 | grimoire, ledger (`Format.ago`), coinbox, stacks, practice. |
| Reduce-Motion-aware animation helper | 3 | `motion(_:value:)` and `appears(from:)` in forge and coinbox (identical code); stacks checks `accessibilityReduceMotion` by hand. |
| Haptics (`sensoryFeedback`) | 4 | forge, grimoire, sprig, cauldron. All use SwiftUI's own API; nothing to wrap. |
| 44 pt minimum targets written as literals | 7 | forge 19, cauldron 10, grimoire, coinbox, tend, practice, almanac. |
| `monospacedDigit()` on changing numbers | 9 | Heaviest in coinbox (28), forge (21), practice (14). |
| `#Preview` | 0 | No app has SwiftUI previews today. |

## 1. Color and theme tokens (11 of 11 apps)

Every app has its own palette file, each written from scratch:

- `forge/UI/Sources/ForgeUI/Theme.swift`: "Plate", oxblood, dark only.
- `coinbox/UI/Sources/CoinboxUI/Theme.swift`: "Ember", ink and fire, dark only. Line for line the same structure as Forge's (same role names, same button styles, same motion helpers), only the hex values differ.
- `ledger/UI/Sources/LedgerUI/Theme.swift`: "Vault", graphite and gold, same role names as forge/coinbox plus named hues.
- `grimoire/UI/Sources/GrimoireUI/Theme/Theme.swift` + bundled `midnight-sun.json` / `midnight-sun-light.json`: the only app with a light variant of Midnight Sun, loaded from JSON with string hex values.
- `stacks/app/StacksKit/Sources/StacksKit/Palette.swift` (`midnight`, `night`, `paper`, `marigold`) and `stacks/app/Stacks/Theme.swift` (`Ink`).
- `sprig/ios/App/Theme.swift`: system colors plus one `Color(light:dark:)` accent.
- `practice/apple/UI/Sources/PracticeUI/Theme.swift`: "Nightshade", the only app besides sprig and grimoire with light and dark values (`dyn(dark, light)`).
- `cauldron/apple/Shared/Theme.swift`: `Color(red:green:blue:)` literals.
- `almanac/AlmanacKit/Sources/AlmanacKit/Theme.swift`, `omen/OmenKit/Sources/OmenKit/Palette.swift`: tarot black and gold; omen's `Palette` also holds the shared widget "plate" (ink, brass, bone, ember).

The source palette is `dotfiles/themes/midnight-sun/palette.json` (navy 950 to 600, text primary/dim/faint, sun accent). Practice and cauldron still name their tokens after it (`night`, `sun`, `ink`).

**Roles are the same almost everywhere**, even where the names drift:

| Role | forge / coinbox / ledger | stacks | practice | cauldron | sprig |
| --- | --- | --- | --- | --- | --- |
| screen ground | `background` | `bg` | `night0` | `bg` | `bg` |
| bars and sheets | `bar` | (surface) | `night1` | (surface) | n/a |
| grouped content | `card` | `surface` | `night2` | `surface` | `card` |
| inputs, quiet buttons | `field` | n/a | `night3` | n/a | `control` |
| pressed, selected | `raised` | `raised` | (night3) | `raised` | n/a |
| separators | `line` | `line` | `rule` | `line` | `line` |
| text / secondary / faint | `text` `dim` `faint` | `text` `dim` `faint` | `ink` `inkDim` `inkFaint` | `fg` `muted` | `.primary` `.secondary` `faint` |
| the one accent | `accent` | `sun` | `sun` | `sun` | `accent` |
| text on accent | `background` (reused) | n/a | `sunInk` | `sunInk` | `onAccent` |
| done / danger | `done` `danger` | `danger` | `sky` `horizon` | `bad` | n/a |

Several files document contrast in comments ("8.1:1 on a card", "`faint` is for decoration only"), but only grimoire tests it (`grimoire/UI/Tests/GrimoireUITests/ThemeTests.swift`).

## 2. Typography

- Text styles are used well in forge, coinbox, ledger and tend (`.headline`, `.subheadline`, `.caption`).
- Hard-coded sizes that skip Dynamic Type: grimoire (50 `.system(size:)`, mostly editor chrome), almanac (62, calendar grid), practice (34), sprig, omen, stacks.
- Serif titles: ledger (`Theme.serif`), sprig, stacks (Literata, `relativeTo: .title2`), practice. Monospaced figures: ledger (`Theme.mono`), practice.
- `practice` maps a point size to the nearest text style in `Theme.title(_:)` so titles follow Dynamic Type: a good pattern.

## 3. Spacing and radius

- `spacing:` literals in every app (practice 177, almanac 80, forge 76, ledger and coinbox 62). Common values: 2, 4, 6, 8, 10, 12, 14, 16, 20, 24.
- Card padding 14 (coinbox `Card`), row insets 12 to 16, screen gutters 16.
- Radii: ledger 3 ("tight corners"), forge/coinbox 10 for fields and 12 for buttons and cards, practice and almanac 8 to 16. Nested radii are never derived from the outer one.

## 4. Components

- **Buttons**: `AccentButtonStyle` (gradient fill, 44 pt, 0.97 press scale), `QuietButtonStyle`, `PressableStyle` in `forge/UI/Sources/ForgeUI/Theme.swift` and the same two in `coinbox/UI/Sources/CoinboxUI/Theme.swift`. Six other apps use `.borderedProminent`.
- **Cards**: `coinbox/UI/Sources/CoinboxUI/Views/Components.swift` (`Card`), `practice/apple/UI/Sources/PracticeUI/SDViews.swift` (`.card()`), `forge/UI/Sources/ForgeUI/Views/ActiveWorkoutView.swift` (`ExerciseCard`), `almanac/Almanac` (`PreviewCard`), `sprig/ios` (`ShareCard`).
- **Chips**: `coinbox/.../Components.swift` (`Pill`), `stacks/app/Stacks/Library/BookRow.swift` (`StatusChip`), `stacks/app/Stacks/Library/FilterBar.swift` (`Pill`), `ledger/UI/Sources/LedgerUI/Views/Components.swift` (`LabelChip`), `cauldron/apple/Shared/Theme.swift` (`MealTag`), `tend/UI/Sources/TendUI/Shared.swift` (`KindTag`). Two shapes: a soft tint (color at 12 to 16% behind colored text) and a solid fill.
- **Section labels**: `ledger/.../Theme.swift` (`caps()`), `tend/UI/Sources/TendUI/Shared.swift` (`SectionHeading`), and inline uppercase + tracking in grimoire, practice, almanac.
- **Empty states**: `ContentUnavailableView` (6 apps), `ledger/.../Components.swift` (`EmptyState`).
- **Themed lists**: `themedList()` in forge and coinbox; the same two modifiers by hand in seven more apps.
- **Summary line**: `StatLine` ("1h 5m · 12,340 lb · 18 sets") in `forge/UI/Sources/ForgeUI/Views/Components.swift`; forge only, so not shared.
- **Segmented choices** (5 Dec 2026, for 0.5.7): `.pickerStyle(.segmented)` in Stacks (`Book/BookView.swift`, `Library/LibraryView.swift`), Hoard, Tend, Ledger, Haunt, Coinbox, Sprig and Practice. `SegmentedPill` draws it in the theme.
- **Thin progress line**: an accent capsule over a line-colored one in `stacks/app/Stacks/Reader/ContentsView.swift`, `stacks/app/Stacks/Library/CoverWall.swift` and `ledger/UI/Sources/LedgerUI/Views/Components.swift`. `ProgressLine`.
- **Scrubber and floating undo capsule**: Stacks only (`Reader/ReaderChrome.swift`'s `BookScrubber` and `JumpOffer`, and the "Center page" capsule in `Reader/ReaderView.swift`). Shared on the owner's request ahead of a third app, shaped generically (`Scrubber`, `UndoToast`).
- **Widget plate** (11 Dec 2026, for 0.11.0): a brass hairline frame 7 pt in with four dots (`PlateFrame`), copied in nine widget targets (Ledger `App/Widgets/LedgerWidget.swift`, Almanac `AlmanacWidget/Plate.swift`, Practice `apple/App/Widgets/Plate.swift`, Omen `OmenKit/.../MediumWidgetView.swift`, Haunt `apple/App/Widgets/HauntWidget.swift`, Sprig `ios/Widget/UpNextWidget.swift`, Stacks `app/StacksWidget/Marigold.swift`, Daily `UI/Sources/WidgetPlate/Plate.swift`, Tarot `app/Widgets/TodayWidget.swift`), the brass eyebrow in five, and a `Plate` colour enum in five. None shows which app or element a widget is. `WidgetFrame` draws the plate on the element's ground with Layout's element mark (`device-layout/UI/Sources/LayoutUI/ProposalViews.swift`'s `WidgetMark`).
- **Sheets and toolbars**: every app uses plain `.sheet` and `ToolbarItem`; `presentationDetents` in 6. No custom sheet chrome worth sharing.

## 5. Formatting

- Relative day labels: `ledger/UI/Sources/LedgerUI/Format.swift` (`Format.due`: Today, Tomorrow, else "Nov 5" with the year when not this year), and similar in grimoire, coinbox, practice, almanac.
- "Ago": `ledger/.../Format.swift` (`Format.ago`), and similar in grimoire, coinbox, stacks, practice.
- Durations: `forge/.../Components.swift` (`Format.duration`: "1h 5m"), practice, almanac.
- Money (`coinbox` `Fmt`), weights (`forge` `Units`) and app dates (`Fmt.shortDate`) are app-specific: they stay in the apps.
- `DateFormatter()` is built inline in forge (11), sprig, practice, ledger; `.formatted(...)` is used widely and is the better default.

## 6. Motion and haptics

- `Animation.snappyUI` (snappy 0.28), `settleUI` (smooth 0.4), `motion(_:value:)` and `appears(from:)` with Reduce Motion fallbacks are duplicated verbatim in forge and coinbox.
- Press feedback: scale 0.97 + snappy 0.15 in forge and coinbox.
- Haptics: `.sensoryFeedback` in forge (set ticked, rest over), grimoire (card reveal), sprig (filter, favorite, saved), cauldron (selection). No wrapper needed; a rule for when to use it is.

## 7. Accessibility

- `accessibilityLabel`: forge 19, almanac 17, cauldron 13, practice 10, stacks 8; grimoire 0, ledger 1, coinbox 1.
- 44 pt targets are written as literals (`minHeight: 44`) rather than a token.
- Contrast is reasoned about in comments in forge and coinbox and tested only in grimoire.

## What this means for SharedUI

Shared (3 or more apps repeat it): palette roles with light and dark, text roles on Dynamic Type, a spacing and radius scale, motion with Reduce Motion, primary and secondary buttons, card, chip, section label, empty state, themed list and screen, relative day / ago / duration formatting, and a contrast test.

Left in the apps: anything domain-shaped (status glyphs, money, weights, calendar cells), editor typography (grimoire), widget plates (omen, almanac), StatLine (forge only), custom sheets and toolbars (nothing repeated beyond the system API).
