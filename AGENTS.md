# Building UI with SharedUI

Rules for any agent writing SwiftUI in an app that depends on SharedUI. Follow them on every screen you touch.

## Setup

- `import SharedUI` (iOS, macOS and watchOS; the Watch is always dark). The app's root view calls `.sharedTheme(.<app>)` once (and each sheet's root on macOS). Never set the theme anywhere else.
- Set `SharedTheme.appDefault = .<app>` once, before any view draws: in the `App`'s `init()` and in each extension's entry point (the widget bundle's `init()`, a share view controller's `viewDidLoad`). It is what draws where no `.sharedTheme` reaches; without it those places draw Midnight Sun and an extra draws magenta.
- `ThemeColor` reads the theme from the view's environment. Where the root's environment doesn't reach (a widget, a toolbar item or popover on some platforms, a new Mac window) it draws `SharedTheme.appDefault` (Midnight Sun if the app never set it): still put `.themeOnly(.<app>)` on that view's root (sets the theme and tint, paints no ground), or pass `SharedTheme.<app>.color(.accent)` where an API takes a `Color`. A widget target links SharedUI and draws its plate from the theme's plate extras (`plateInk`, `brass`, `bone`…).
- Run `scripts/check` in shared-ui after changing it, and the app's own `scripts/check` after changing the app.
- Moving an app over, or wiring the lint rules into one: follow [docs/adopting.md](docs/adopting.md).
- A redesign from a design tool (Juice): brief it from `docs/reference/<theme>.brief.txt` and send the pick here before building it; follow [docs/juice.md](docs/juice.md). A picked look lands in this package, never as app-local styling.
- Moving an app to a newer SharedUI: `scripts/update-apps <app>` from a shared-ui checkout, not by hand; `scripts/app-versions` says where each app is.
- Building and installing many apps at once: `scripts/deploy-apps [app…]` (side by side; Mac only through each app's `scripts/install-mac`). Season icons on iPhone: `.followsLookIcons()` on the root view and `SeasonIconsRow` in settings, never an icon switcher of the app's own; see [Season icons](docs/adopting.md#season-icons-iphone).

## Tokens, never literals

- Color: `ThemeColor.<role>` only. Roles: `background` (screens), `bar` (bars, sheets), `card` (grouped content), `field` (inputs, secondary buttons), `raised` (pressed, selected), `line` (separators), `text`, `dim` (secondary text), `faint` (decoration and disabled only, never text to read), `accent` (what you can act on), `accentBright`, `onAccent` (text on an accent fill), `done`, `danger`, `warning` (needs attention but isn't an error: a plan that falls short, something running low; pair it with a symbol or word), `info`, `record` (rare highlights such as personal bests).
- Where SwiftUI wants a view, not a style: `ThemeColor.card.view` (e.g. `.listRowBackground(ThemeColor.card.view)`). Where it wants a `Color`: `SharedTheme.<app>.color(.accent)`.
- See-through fills: `ThemeOverlay.selection` (a selected row; give its supporting line `ThemeColor.text`), `.scrim` (behind a drawer or palette the app draws), `.shadow` (`.shadow(color: ThemeOverlay.shadowColor, …)`), `.lift` (`ThemeOverlay.liftColor`, the light shadow under an undo bar or thumbnail), `.band` (a column or row set apart: weekend columns, alternate rows; a theme may tint its own). Never `Color.black.opacity(…)`.
- A role as a soft fill behind its own text: `ThemeColor.warning.soft()` (a callout, 12%), `.soft(.mark)` (marked text, a search hit, 18%). Never `.opacity(0.12)` on a role.
- A color that is data (a label's stored hex, with or without an alpha after it): `RGB(hex: text)?.color ?? SharedTheme.<app>.color(.dim)`; `Chip(name, color:)` draws it; a letter or symbol on it is `rgb.ink` (black or white).
- System-look apps (Sprig, Tend, Haunt, Lore) use a system theme: grounds, lines and text roles are the platform's own colors, the accent is the app's. There, leave `List`s alone (`.listSurface()` does nothing, rows need no background), and a system `.borderedProminent` button's label takes `.onProminentButton()`. `.primary` and `.secondary` label styles are fine only in these apps; everywhere else write `ThemeColor.text` and `.dim`, which are the same colors under a system theme.
- An app's own colors beyond the roles (a kind tint, a highlight, a chart stop) are the theme's `extras`: name each once in the app (`extension ThemeExtra { static let coral = ThemeExtra("coral") }`) and use it like a role. Their values still live in the look files (`looks/standard.json`). An extra marked `isSurface` is a fill or decoration with no contrast promise (Haunt's `sunFill` for a star or a dot; `sun` is the one for text): never set text in it.
- Never write `Color(red:…)`, `Color(hex:…)`, `Color(white:…)`, `#colorLiteral`, a named color as a style (`.red`, `Color.orange`, `.tint(.blue)`), `.system(size:)` or `cornerRadius: 12`. The consumer lint rules fail the check on them, and each message names what to use instead.
- Never turn a check off to get past it. A `swiftlint:disable` or `swiftformat:disable` in app code fails the check unless it is listed with a reason in the app's `lint/suppressions.allow`; fix the code first, and never edit `lint/shared-ui/`. A file the rules can't apply to (it wraps the font API itself) gets no comment: list it as `file | exclude | reason`.
- Each app keeps its own palette as its theme; what apps share is the roles, type, spacing, radius and motion. Never move one app onto another app's theme.
- A color you need doesn't exist? Add a role in the code, or a theme value in `looks/standard.json` (then `scripts/reskin`), and run the contrast tests. Don't add it in the app.
- Text: `.textRole(.display | .title | .titleSmall | .headline | .body | .callout | .secondary | .footnote | .caption | .columnHeader | .fine | .label)` and the figures `.figureSmall | .figureFootnote | .figureSecondary | .figureCallout | .figure | .figureMedium | .figureLarge | .figureHero`. Pick by job, not size: `.titleSmall` names a group or column in the title face; `.callout` is a dense row's main text; `.fine` (11 pt) is the smallest text allowed, for a dense grid or an axis; `.columnHeader` names a table's columns (`.label` is the capitals). Any number that changes is a figure at the size of the text beside it; `.figureMedium` for summary totals, `.figureLarge` for the one big number, `.figureHero` for the amount on a keypad screen. Figures and titles take the theme's designs, so never set a design by hand; the title face at another size is `.titleFace(.footnote)`, or `.titleFace(size: 24, relativeTo: .title2)` where iPhone and Mac must match. Another weight is `.textRole(.secondary, weight: .semibold)`, never `.font(….weight(…))`. System text styles (`.font(.subheadline)`) are allowed; fixed sizes are not, except `Font.drawing(size:)` inside a drawing scaled as a whole (a widget plate).
- Controls (chips, dropdowns, the filter bar, segments, tables) take their shape, height and on/off look from the theme's `controls` (`ControlLook`). Restyle one kind for the app with `.menuChipStyle`, `.dropdownStyle` or `.filterBarStyle` (an app's own style conforms to the protocol of the same name), and one view with `.controlLook { … }`; never redraw a control to change its look.
- Text size: `.sharedTextDensity(.compact)` sets dense chrome (a sidebar, a pane bar) at the Mac's sizes on every platform; `.sharedTextScale(x)` at the root applies an app's own zoom. To stop a fixed grid growing past what fits, cap it: `.dynamicTypeSize(...DynamicTypeSize.xLarge)`.
- Spacing: `Space.xxs 2, xs 4, s 8, m 12, l 16, xl 24, xxl 32`. Screen gutters and card padding are `Space.l`; between sections `Space.xl`.
- Radius: `Radius.xxs 2, xs 4, small 6, control 10, card 12, sheet 20`, plus `widget 22` and `widgetInset 16` for a widget's own edge and a frame inside it; always `style: .continuous`. A fill inside a rounded shape uses `Radius.nested(in: outer, padding: p)` so corners stay concentric.

## Which component for which job

| Job | Use |
| --- | --- |
| The one main action on a screen | `Button(…).buttonStyle(.primary)` (`.primary(compact: true)` inline; `.primary(compact: true, capsule: true)` for the pill that repeats in each row, like "Start"). `.disabled(true)` draws the disabled look; `.controlSize(.small)` is the 28 pt Mac size |
| Other actions | `.buttonStyle(.secondary)` (`Button(role: .destructive)` reads in the danger color with a danger outline), or a plain toolbar/menu button |
| A custom-drawn tappable thing (chip, card, row) | `.buttonStyle(.pressable)` |
| Grouped content outside a `List` | `Card { … }` or `.cardSurface()`; `.cardSurface(.compact)` in a Mac list or dense column; `.cardSurface(.rows)` around rows that pad themselves; `.cardSurface(.roomy)` for a reading surface (a journal day, a page body) on a wide screen; `hugsContent: true` in a flow row; `.insetSurface()` for a block on the field color set into a card; `.cardSurface(.compact, edge: color)` for a row whose color is data (an event in its calendar's color). A card's outline or shadow is the theme's `cardStyle`: never draw one by hand |
| A row edited in place (an outliner block) | `.editHighlight(isEditing: editing, isHovered: hovering)`: never a hand-drawn outline or ring |
| Rows in a `List`/`Form` | the list gets `.listSurface()`, each section `.listRowBackground(ThemeColor.card.view)` (in a glass theme that is the glass fill; never draw a glass fill or a material yourself). A list section gets no card outline in an outlined theme: where the outline matters, put the group in `.cardSurface(.rows)` in a scroll view instead of a `List` |
| A scroll view screen | `.screenSurface()`, never `.background(ThemeColor.background)` (it hides a glass theme's glow) |
| A button on the bottom edge over a scrolling screen | `.safeAreaInset(edge: .bottom) { button.padding(Space.l).bottomBarSurface() }`, not `.background(.bar)` |
| Accent or status text on a field (an input, an inset block) | `ThemeColor.accent.onField` |
| A short status or tag | `Chip("Today", tone: .accent)`; `filled: true` for the one that must stand out; `size: .large` for a row's main amount; `Chip(name, color:)` for a stored color; `Chip(systemImage:label:)` for a symbol alone; `trailingSystemImage: "chevron.down"` on a `Menu`'s label; `.outlined()` for a quiet thin-outline chip; `.quiet()` for an empty amount; `.multicolorSymbol()` when the symbol's own colors matter (weather) |
| A filter or choice you tap on and off | `FilterChip("Unread", isOn: on) { … }`; `look: .soft` when several are on or for a search term (`trailingSystemImage: "xmark"`); `detail:` for a count; `outline: .rounded`; `strikesWhenOff:` for one that hides things; `look: .outlined` when off chips should recede; `.onLongPress("Show only these") { … }` for a second action; `.tint("topicIdeas")` to color a chip by group with a theme extra. On iPhone a row of them is 44 pt tall |
| A few summary numbers side by side | `StatTileRow { StatTile("12", label: "Sets") … }` |
| A row's symbol on a tinted square | `IconTile(systemImage:, tone:)`, or `color:` for a stored color |
| Two to twelve choices in one control (a status, a range, a layout) | `SegmentedPill("Status", selection: $status, options: Status.allCases) { $0.label }` instead of `Picker(…).pickerStyle(.segmented)`; `.segmentImage(iconOnly: true) { $0.symbol }` for icons; `.controlSize(.small)` in a toolbar, inside `ControlToolbarItem(placement:) { … }` so the iOS 26 glass platter stays off its track (never `.fixedSize()` or `.sharedBackgroundVisibility` by hand); more than five scroll; fewer than two or more than twelve (a list known only at run time) draw a `Dropdown` by themselves |
| A filter you pick values for from a menu ("Genre", "Within 30 min") | `MenuChip("Genre", selection: $genres, options:) { $0.name }` (a `Set` for several, an optional for one or none, `resting:` for one always; `.optionImage { symbol }`, `.optionColor { color }` on the options, `.menuFooter { … }` for items after them); never a `Menu` around a `Chip` |
| A row of filters | `FilterBar(count: "12 shown", clear: …) { MenuChip… FilterChip… } trailing: { SortMenu(selection:, options:, ascending:) { $0.name } }`; `.filterBarStyle(.inline)` for one line, `.filterBarStyle(.wrapping)` to show every chip on as many lines as they need; `.filterBarGutter(0)` on a screen that already pads its content (never a negative padding). A foldable group in a `List` is `DisclosureSection(title, count:, isExpanded:) { rows }`, never a `DisclosureGroup`, which makes its rows one row |
| A value to change, outside a form row | `Dropdown("Status", selection:, options:) { $0.name }` (`.optionImage`, `.optionColor`, `sections:`, `.searchable()`, `.searchPrompt("Search places")`, `.menuFooter`); `.dropdownStyle(.swatch)` for a color menu drawn as its swatch alone, `.valueOnly` beside a field; a long list opens a searchable `OptionList` on its own |
| A table | SwiftUI `Table` with `.sharedTable()`; `SelectionBar(count:, onClear:) { actions }` while rows are selected; `CheckBox(isOn:, label:)` for a selection column, `CheckBox("Lock", isOn:)` for a box with its word (the word toggles it; never a button of your own beside it), `.fillsRow()` so the whole row toggles it, `.checkBoxStyle(.done)` or `.done(size:ring:tickScale:)` (a to-do's empty box that fills with a tick; `ring: ThemeColor.dim` for an outline that reads at 3:1) or `ThemedCheckBoxStyle(fill:tick:size:cornerRadius:emptyWhenOff:ring:tickScale:)` for another box, `CheckBoxMark(isOn:)` for the box alone inside a row's own button; `ColumnHeaderRow { ColumnHeader(…) }` (`.width(80)`, `.minWidth(_:)`, `.wraps()`, an `AttributedString` title) and `TableFooter` over and under rows a list draws |
| Chips that wrap | `FlowLayout { … }` |
| A position you drag through (a book, a track) | `Scrubber(value:, accessibilityLabel:, step:, onCommit:) { f in ScrubberPreview(title:, detail:) }`; `dragging:` to follow the finger elsewhere |
| A thin read-so-far line | `ProgressLine(fraction)` (2 pt; `tone: .done / .warning / .danger` when it shows status; `thickness:` up to 4; `label:` when nothing beside it says the amount) |
| A home-screen widget | `WidgetFrame("Today", element: .earth, size: .small) { content }` (`.medium`, `.large`) at the widget view's root (`WidgetFrame(element:size:)` with no eyebrow, for content with headings of its own); the content has the whole width. A widget shows no app icon: never pass the deprecated `icon:`, and never draw the app's icon or plate inside a widget. The element shows by the ground, the frame and its sign on the frame's top line; with `.contentMarginsDisabled()` on the configuration; the content draws in `Font.drawing` and `PlateInk.bone / .brass / .muted`, `WidgetEyebrow` for a heading; `WidgetPreview(.small, element:) { … }` outside WidgetKit. Never a `containerBackground` or plate frame of the app's own. The look (standard, winter, any other) is `SharedLook.current`, set first in the app's and the widget bundle's `init()` from `SharedLook(appGroup:)`; the frame, `PlateInk` and the themes follow it (a widget on another element than its app's takes `PlateInk.bone(on: element)`) |
| A floating one-action offer (undo, "Back to page 40", "Center page") | `UndoToast(title, systemImage:, action:, onDismiss:)`, shown with `.enters(from: .bottom)`; no `onDismiss`, no X |
| A floating message that clears itself, with nothing to do ("Synced", "Saved") | `StatusToast(message, systemImage:)`, the same capsule with no button; the app clears it and posts a VoiceOver announcement |
| Rows of a group outside a `List` | `RowGroup { ListRow(title, subtitle:, value:, chevron:) … }` (`.overline(id)` or `.overline(Text)` for a colored part, `.done()`, `.titleLineLimit(1)` as needed): the card, 44 pt rows and inset hairlines. `ToggleRow` (`leading:` for a mark before the title), `CheckRow` (a to-do with `CheckCircle`), `StepperRow`, `DateRow`, `PickerRow` for rows with a control (`sections:`, `.optionImage`, `.optionColor`, `.searchable()`, `.searchPrompt(_:)`, `.keyHint("S")`, `.menuFooter`, `.compact()` for a footnote-size setting under a main row), `MultiPickerRow` for several values, `PopoverRow(title, value:, isPresented:) { the app's own picker }` for a calendar or list of its own (a fitted sheet on iPhone; `.sheetDetents` for others); `.separatorAtRowStart()` on a form row that starts with a `TextField`; `ListRow(…).keyHint("L")`. In a `Form` or `List`, put `.rowsInList()` on it. A row `ListRow` can't draw goes in `ListRowFrame { … }`. Never a row struct of the app's own for this shape |
| A card's title line with "See all" | `CardHeader(title, actionTitle:, action:)` first inside the `Card` |
| A text input | `TextField(…).fieldSurface()` (`error:` puts a message under it; `isFocused:` outlines it in the accent while editing); `SearchField` for a search box; `NoteField` for a note that grows |
| A note set into a screen ("Backup ready", "Budget near limit") | `Notice(title, message:, tone:)`, never a hand-drawn banner |
| A button that is only a symbol | `.buttonStyle(.icon)` (`.icon(prominent: true)` for the one add button) with an accessibility label; `.badgeCount(n)` for a count on its corner |
| A goal's progress as one number | `ProgressRing(fraction)` |
| A sheet's Cancel and Done | `.sheetActions(onCancel:onDone:)` in a sheet with a `NavigationStack`, `SheetHeader` in one without; `.themedSheet(detents:)` on the content |
| A swipe action | SwiftUI's `.swipeActions`, tinted by role: `.tint(ThemeColor.danger)` to delete, `.tint(ThemeColor.warning)` to archive |
| A label over a group | `SectionLabel("New records", count: n)`; in a `List`, as the section `header:`; `CollapsibleSectionLabel(…, isExpanded:)` for a group you can fold |
| Nothing to show yet | `EmptyState(title, systemImage:, message:) { optional action }` |
| Dates and durations | `DisplayFormat.day` (`weekday: true` for "Wed, Nov 5"), `.ago`, `.duration(seconds:)`, `.summary([...])` |

Domain views (status glyphs, money, weights, calendar cells) stay in the app. Build them from tokens.

## Current SwiftUI, not the old calls

The lint rules also fail on calls that newer ones replaced:

| Don't write | Write |
| --- | --- |
| `.foregroundColor(x)` | `.foregroundStyle(x)` |
| `.cornerRadius(x)` | `.clipShape(.rect(cornerRadius: Radius.card, style: .continuous))` |
| `NavigationView` | `NavigationStack`, or `NavigationSplitView` for a sidebar |
| `.tabItem { … }` | `Tab("Title", systemImage: "…") { … }` |
| `.onChange(of: x) { value in … }` | `.onChange(of: x) { old, new in … }` or `{ … }` |
| `Task.sleep(nanoseconds:)` | `Task.sleep(for: .seconds(1))` |

Also, without a lint rule: a real `Button` instead of `.onTapGesture` unless you need the tap's location or count, and `@Observable` instead of `ObservableObject`.

## Accessibility (required)

- Dynamic Type: text roles or system text styles only. Check every screen at the largest accessibility size; nothing truncates that matters, layouts wrap instead of clipping.
- VoiceOver: every icon-only button gets `.accessibilityLabel("Delete set")`. Decorative images get `.accessibilityHidden(true)`. Combine a row's parts with `.accessibilityElement(children: .combine)` when they read as one thing. Group headers get `.accessibilityAddTraits(.isHeader)` (`SectionLabel` does).
- Contrast: body text 7:1, secondary text and accent 4.5:1, decoration 3:1. The theme tests enforce this for every role pair in `ThemeContrastTests`; don't put text on a fill those tests don't cover.
- Targets: anything tappable is at least `Target.minimum` (44 pt) in both directions, drawn smaller if needed with a larger `.contentShape`. Targets never overlap.
- Never use color alone to carry meaning: pair it with a symbol or a word.

## Live reload (Mac apps)

A Mac app picks up a new build by itself: he never quits an app to get one. Never quit his running apps or replace a
running app's bundle yourself; the app does the swap.

- The app calls `LiveReload.start()` first in its `App`'s `init()` (after `SharedTheme.appDefault`). A view with work
  he would lose (unsaved edits, a draft) adds `.holdsLiveReload(hasUnsavedEdits)`. Keep the selected screen and open
  item in `@AppStorage`, not `@State` or `@SceneStorage`, so they come back after a reload.
- Install only with the app's `scripts/install-mac` (shared-ui's `templates/install-mac`, synced by
  `scripts/sync-install`), never `cp`, `ditto`, `rsync`, `rm`, `pkill` or `osascript quit`. It runs SharedUI's
  `install-mac-app` from the pinned revision: with the app running it stages the build beside it
  (`.<Name>.app.staged`) and never writes the running bundle; with none running it installs it at once.
  Everything in one place: [docs/live-reload.md](docs/live-reload.md).
- The app reloads only when nothing holds it, no sheet is open and he isn't using it: it is in the background, or he
  hasn't touched the keyboard or mouse for two minutes. It comes back in the background if it was there, with its
  windows where they were. A build that quits at once is replaced by the previous one by itself.
- iPhone, iPad and Watch apps need nothing: installing a build there already replaces the app.
- Changing this: `scripts/live-reload-probe` checks it end to end with a throwaway app, off screen, never one of his.

## Logging

Log failures with `AppLog` (categories `sync`, `store`, `network`): `AppLog.store.failed("saving the draft", id: draft.id, error)`.
Ids, counts and error kinds only, never what someone typed or a server's text. An app's Core package gets it from the
`SharedLog` product; SharedUI re-exports it. Details in docs/adopting.md ("Moving from 0.8.1 to 0.9.0").

## Motion

- Use `.animate(Motion.standard, value: x)` instead of `.animation(_:value:)`, and `.enters(from: .bottom)` instead of a hand-made transition. Both fall back to a short fade under Reduce Motion.
- Durations: `Motion.press` 150 ms (press feedback), `Motion.standard` 280 ms (toggles, rows), `Motion.settle` 400 ms (rearrangements). Nothing longer, nothing bouncy, no `.spring` with bounce.
- Press feedback is the button styles' job (`Motion.pressScale` 0.96). Don't add `scaleEffect` on press by hand.
- Animate changes the user caused. Don't animate a screen's first appearance.
- Haptics: SwiftUI's `.sensoryFeedback` only, and only for a completed action (`.success`), a stepped value (`.selection`) or a timer ending (`.impact`). Never on every tap.

## Adding a component

1. Show it's repeated: at least 3 apps draw the same thing (cite the files in `docs/survey.md`). Otherwise it stays in the app.
2. Put it in `Sources/SharedUI/Components/<Name>.swift`, public, built only from tokens. No app types, no app names.
3. Give it a `#Preview` that sets `.sharedTheme(…)`, with its variants side by side.
4. Any logic (mapping, formatting, layout math) goes in a function with a test in `Tests/SharedUITests`.
5. Accessibility: labels, header traits, 44 pt target if tappable, Dynamic Type at the largest size.
6. Add it to the table above and to the README's list.
7. `scripts/check` passes. Commit.

## Releasing

- Only `scripts/release <version>` makes a tag. It refuses unless the tree is clean on `main` and pushed, README and
  `docs/adopting.md` name the version, GitHub CI passed on that exact commit (every job), and at least two consumer
  apps (`releaseBuild` in `scripts/apps.json`) build against the commit for macOS and the iOS simulator. Never
  `git tag` by hand.
- At most one release a day, unless an app is blocked without it: then `--blocked "<app>: why"`, which goes in the
  tag message. Batch the day's changes into one version instead.
- Then move the apps with `scripts/update-apps --commit`: one bump-only commit per app (the version pin and the
  resolved file, nothing else).
