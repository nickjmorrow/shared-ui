# What the apps still build by hand (survey, 6 Dec 2026)

Grep-based survey of the 12 apps' Swift code (sonnet scout). Counts are grep hits, not a full read.

SharedUI components by apps using them: EmptyState 12, Buttons 12, Chip 11, Card/cardSurface 11, SectionLabel 10,
FilterChip 6, ProgressLine 4, IconTile 4, SegmentedPill 4, StatTile 2, UndoToast 2, Scrubber 1, StatusToast 1, EditHighlight 1.

| # | Hand-rolled piece | Apps | Example |
|---|---|---|---|
| 1 | List row (title, subtitle, trailing value, chevron) | 9 apps, 20+ structs | ledger Components.swift IssueRow, sprig ItemRow.swift |
| 2 | Sheet chrome (Cancel/Done toolbar, detents) | 8 apps, 50+ toolbars | cauldron ListScreen.swift, tend CardReviewView.swift |
| 3 | Swipe actions (delete, archive, done) | 8 apps | grimoire ListViews.swift, ledger PhoneRootView.swift |
| 4 | Toggle / settings rows | 8 apps, 32 sites | stacks ReaderSettings.swift |
| 5 | Text, add and amount fields | 11 apps, 128 TextFields | cauldron AddBar, coinbox AmountField, forge ValueField |
| 6 | Completion checkbox | 7 apps | cauldron CheckMark, tend Shared.swift, ledger Theme.swift |
| 7 | Inline notice banner | 4 apps, 6 structs | haunt ProblemBanner, tend ConflictBanner, almanac Banner |
| 8 | Collapsible group header with count | 4 apps | ledger Components.swift, stacks BandHeader |
| 9 | Filter bar with menu chips and "+N" | 4 apps | stacks FilterBar.swift, haunt MenuChip |
| 10 | Stepper | 5 apps | raw system Stepper |
| 11 | Date picker rows | 4 apps | raw DatePicker |
| 12 | Search with debounce | 2 apps | ledger SearchIf, stacks DebouncedSearch |
| 13 | Tag picker, sidebar row | 2 apps each | same names, different code |

Not found anywhere: progress rings, avatars, badge counters.

## Still app-made after the 0.6.x rollout (candidates, not planned)

| Piece | App | Why it stayed |
|---|---|---|
| Month grid (tiled days) | Haunt, Almanac | no shared month grid |
| Pull-down chip (a chip that opens a menu) | Haunt | Chip has no menu form |
| Due-date picker with quick options and a calendar popover | Ledger | DateRow is a compact picker only |
| Property card with key hints and glyphs in values | Ledger (Mac) | PickerRow draws text only |
| Top-aligned plan rows (tick or time column, chips, disclosure, links) | Practice | ListRowFrame centres its content |
| Square checkbox | Cauldron | its house rule; draws like CheckCircle |
