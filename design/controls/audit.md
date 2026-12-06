# Dropdowns, filters and table controls: audit and shortlist (6 Dec 2026)

Twelve apps on SharedUI were looked through on iPhone screens with sample or invented data (Stacks, Sprig, Almanac,
Coinbox, Forge, Grimoire, Tend) and read in code everywhere, Mac included (no Mac window was opened). The full
per-app notes and screenshots stay outside this repo. Scores: 1 polished, 5 rough.

## What the apps draw today

| Control | Apps | Sites | Today | Worst score |
|---|---|---|---|---|
| Pull-down filter chip (a chip that opens a menu of choices) | Stacks, Haunt, Ledger, Coinbox | ~15 | three hand-made copies (`Pill`, `MenuChip`, `chip()`), three different "active" looks; Ledger's has no chevron and fakes checkmarks with "✓ " text | 3 |
| Filter bar (chips in a row + sort + clear + count) | Stacks, Haunt, Ledger, Sprig, Forge, Coinbox | 7 | sort pushed off the right edge on iPhone (Stacks), chips overflow (Haunt), Clear and counts as loose text | 3-4 |
| Dropdown / value menu (a label and a chosen value you change) | Coinbox, Ledger, Haunt, Almanac, Cauldron, Practice, Stacks, Forge, Tend | 50+ | raw system `Picker`s, bare text menus with no affordance (Ledger quick-add), hex-text colour menu (Ledger), unsearchable long lists (Coinbox categories ×8, Haunt places) | 4-5 |
| Searchable option list (a long list you filter as you type) | Coinbox, Haunt, Ledger | 10 | none; Coinbox works around it with a sheet, Ledger's parent popover has rows with no selection | 4 |
| Sort menu | Stacks, Haunt, Grimoire, Ledger | 5 | plain label (Stacks), a chip (Haunt), segmented control misaligned with search (Grimoire) | 3-4 |
| Table controls (Mac `Table` headers and sorting, selection bar, counts, empty state) | Coinbox, Stacks, Haunt, Ledger | 4 tables | only Haunt sorts by header; Coinbox's selection bar is raw bordered buttons and a system checkbox; counts as loose text | 4 |
| Raw segmented control where `SegmentedPill` would do (icon-only, 6+ options, toolbar size) | Stacks, Ledger, Coinbox, Practice, Grimoire, Almanac | 13 | system segmented in themed screens; `SegmentedPill` lacks icons, a toolbar size and more than 5 options | 3 |
| Collapsible group with count | Practice (14), Cauldron, Ledger, Stacks | 18+ | raw `DisclosureGroup`; `CollapsibleSectionLabel` exists but has no trailing action | 3.5 |
| Wrapping chip layout | Sprig, Cauldron, Tend | 4 | each app's own flow layout | 2 |

## Shortlist, in build order

Dropdowns, filters and tables first, as asked; inside each group, by apps × roughness.

1. **`MenuChip`**: a pull-down chip. Single or multi choice, shows the current value ("Genre: Fiction +2"), chevron,
   one active look per theme, sort variant. Replaces the three copies. (4 apps)
2. **`FilterBar`**: the row that holds filter chips, with a pinned trailing slot (sort) that never scrolls away,
   a Clear that appears in place, and a result count. (6 apps)
3. **`Dropdown`** (a value button that opens a menu) and **`PickerRow` 2**: glyphs and key hints in options, a real
   chevron, real checkmarks; inline and row forms. (9 apps)
4. **`OptionList`**: a searchable list in a popover (Mac, iPad) or sheet (iPhone) for long lists, used by `Dropdown`
   past a threshold. (3 apps)
5. **`SortMenu`**: field plus direction, as a chip or a toolbar button; feeds a `Table`'s `sortOrder` too. (4 apps)
6. **Table kit**: `.sharedTable()` for a SwiftUI `Table` (the card ground, the accent selection, stripes from the
   theme; header type and row height stay the system's, which SwiftUI doesn't open to styling), `SelectionBar`
   ("3 selected" + actions), `ColumnHeaderRow`/`ColumnHeader` and `TableFooter` for list-built tables, `CheckBox`.
   (4 apps)
7. **`SegmentedPill` 2**: icon segments, a toolbar size, scrolling past five options. (6 apps)
8. **`CollapsibleSectionLabel` action slot** and `.disclosureGroupStyle(.themed)`. (4 apps)
9. **`FlowLayout`** for wrapping chips. (3 apps)

Not taken: Ledger's due-date quick-pick popover and the month grid stay app-made for now (one or two apps each).

## How each app restyles them

Behaviour and structure are shared; looks come from three layers, each overriding the one before:
1. **Theme tokens**: a new `SharedTheme.controls` (`ControlLook`): shape (capsule, rounded, square), density
   (compact, regular, roomy), active look (solid, soft, outlined, underline), menu ink and chevron style.
2. **Per-component style protocols**, like SwiftUI's `ButtonStyle`: `MenuChipStyle`, `FilterBarStyle`,
   `DropdownStyle` (and SwiftUI's own `DisclosureGroupStyle`). An app sets one with `.menuChipStyle(.myApp)` and draws
   the parts any way it likes from a configuration (title, value, isActive, the look) without forking the behaviour.
   Tables have no style protocol: SwiftUI doesn't let a `Table`'s header or rows be restyled, so they take the
   token, `.sharedTable()`, and the shared selection bar and headers.

As built in 0.7.0: everything above. Not built: a `Table` style protocol (see 2), Ledger's due-date popover, the
month grid.
3. **Modifiers on one instance** for a single site.
