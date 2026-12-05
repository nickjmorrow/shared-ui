# Building UI with SharedUI

Rules for any agent writing SwiftUI in an app that depends on SharedUI. Follow them on every screen you touch.

## Setup

- `import SharedUI`. The app's root view calls `.sharedTheme(.<app>)` once (and each sheet's root on macOS). Never set the theme anywhere else.
- Run `scripts/check` in shared-ui after changing it, and the app's own `scripts/check` after changing the app.
- Moving an app over, or wiring the lint rules into one: follow [docs/adopting.md](docs/adopting.md).

## Tokens, never literals

- Color: `ThemeColor.<role>` only. Roles: `background` (screens), `bar` (bars, sheets), `card` (grouped content), `field` (inputs, secondary buttons), `raised` (pressed, selected), `line` (separators), `text`, `dim` (secondary text), `faint` (decoration and disabled only, never text to read), `accent` (what you can act on), `accentBright`, `onAccent` (text on an accent fill), `done`, `danger`, `warning` (needs attention but isn't an error: a plan that falls short, something running low; pair it with a symbol or word), `info`, `record` (rare highlights such as personal bests).
- Where SwiftUI wants a view, not a style: `ThemeColor.card.view` (e.g. `.listRowBackground(ThemeColor.card.view)`).
- An app's own colors beyond the roles (a kind tint, a highlight, a chart stop) are the theme's `extras`: name each once in the app (`extension ThemeExtra { static let coral = ThemeExtra("coral") }`) and use it like a role. Their values still live in `Themes.swift`.
- Never write `Color(red:…)`, `Color(hex:…)`, `Color(white:…)`, `#colorLiteral`, `.system(size:)` or `cornerRadius: 12`. The consumer lint rules fail the check on them, and each message names what to use instead.
- Never turn a check off to get past it. A `swiftlint:disable` or `swiftformat:disable` in app code fails the check unless it is listed with a reason in the app's `lint/suppressions.allow`; fix the code first, and never edit `lint/shared-ui/`.
- Each app keeps its own palette as its theme; what apps share is the roles, type, spacing, radius and motion. Never move one app onto another app's theme.
- A color you need doesn't exist? Add a role or a theme value in `Sources/SharedUI/Tokens/Themes.swift`, then run the contrast tests. Don't add it in the app.
- Text: `.textRole(.display | .title | .headline | .body | .secondary | .footnote | .caption | .columnHeader | .label | .figureSmall | .figure | .figureMedium | .figureLarge)`. `.figureSmall` for small counts and ids beside text, `.figure` for any number that changes, `.figureMedium` for summary totals (a header's In / Out / Net), `.figureLarge` for the one big number. Figures take the theme's `figureDesign` (Coinbox's are rounded), so never set a design on a number by hand. `.columnHeader` names a table's columns (semibold caption, not capitals; `.label` is the capitals). System text styles (`.font(.subheadline)`) are allowed; fixed sizes are not.
- Spacing: `Space.xxs 2, xs 4, s 8, m 12, l 16, xl 24, xxl 32`. Screen gutters and card padding are `Space.l`; between sections `Space.xl`.
- Radius: `Radius.small 6, control 10, card 12, sheet 20`, always `style: .continuous`. A fill inside a rounded shape uses `Radius.nested(in: outer, padding: p)` so corners stay concentric.

## Which component for which job

| Job | Use |
| --- | --- |
| The one main action on a screen | `Button(…).buttonStyle(.primary)` (`.primary(compact: true)` inline) |
| Other actions | `.buttonStyle(.secondary)`, or a plain toolbar/menu button |
| A custom-drawn tappable thing (chip, card, row) | `.buttonStyle(.pressable)` |
| Grouped content outside a `List` | `Card { … }` or `.cardSurface()` |
| Rows in a `List`/`Form` | the list gets `.listSurface()`, each section `.listRowBackground(ThemeColor.card.view)` |
| A scroll view screen | `.screenSurface()` |
| A short status or tag | `Chip("Today", tone: .accent)`; `filled: true` for the one that must stand out |
| A label over a group | `SectionLabel("New records", count: n)`; in a `List`, as the section `header:` |
| Nothing to show yet | `EmptyState(title, systemImage:, message:) { optional action }` |
| Dates and durations | `DisplayFormat.day`, `.ago`, `.duration(seconds:)`, `.summary([...])` |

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
