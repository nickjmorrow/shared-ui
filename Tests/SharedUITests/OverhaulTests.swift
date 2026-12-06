import SwiftUI
import Testing
@testable import SharedUI

/// The pieces added in the component overhaul (0.6.0): what they draw reads in every theme, and what you tap is a
/// target.
@MainActor
struct OverhaulTests {
    var swatches: [(String, Swatch)] {
        SharedTheme.all.flatMap { theme in [("\(theme.name) dark", theme.dark)] + (theme.light.map { [("\(theme.name) light", $0)] } ?? []) }
    }

    func size(_ view: some View, width: CGFloat = 390) -> CGSize {
        let root = view.sharedTheme(.midnightSun)
        #if os(macOS)
        return NSHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #else
        return UIHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #endif
    }

    /// A badge's count and a check's mark are read on the status fill: text at 4.5:1.
    @Test func whatSitsOnAStatusFillReads() {
        for (name, s) in swatches {
            for role in [ColorRole.done, .danger] {
                let ink = OnStatus.pick(on: s[role], swatch: s)
                #expect(ink.contrast(with: s[role]) >= 4.5, "\(name): on \(role) \(ink.contrast(with: s[role]))")
            }
        }
    }

    /// A notice's title, message, symbol and action read on its tint over the screen and over a card.
    @Test func noticeTextReadsOnItsTint() {
        for (name, s) in swatches {
            for tone in Notice.Tone.allCases {
                for role in [ColorRole.text, .dim, .accent, tone.role] {
                    let ink = NoticeInk.resolve(role, tone: tone.role, swatch: s)
                    for ground in [s.background, s.card] {
                        let tinted = s[tone.role].blended(over: ground, opacity: SoftTint.callout.opacity)
                        #expect(ink.contrast(with: tinted) >= 4.5, "\(name) \(tone) \(role): \(ink.contrast(with: tinted))")
                    }
                }
            }
        }
    }

    /// A check circle's ring is decoration (a not-done to-do is also told by its unstruck title), but a done circle
    /// must show on a card: the done fill at 3:1.
    @Test func aDoneCircleShowsOnACard() {
        for (name, s) in swatches { #expect(s.done.contrast(with: s.card) >= 3, "\(name): \(s.done.contrast(with: s.card))") }
    }

    @Test func rowsAndControlsAreAtLeastATargetTall() {
        #expect(size(ListRow("Title only")).height >= Target.minimum)
        #expect(size(ToggleRow("Sync", isOn: .constant(true))).height >= Target.minimum)
        #expect(size(CheckRow("Buy milk", isDone: .constant(false))).height >= Target.minimum)
        #expect(size(StepperRow("Sets", value: .constant(4))).height >= Target.minimum)
        #expect(size(TextField("Name", text: .constant("")).fieldSurface()).height >= Target.minimum)
        #expect(size(SearchField("Search", text: .constant("bread"))).height >= Target.minimum)
        #expect(size(Button {} label: { Image(systemName: "plus") }.buttonStyle(.icon)) == CGSize(width: Target.minimum, height: Target.minimum))
        #expect(size(SheetHeader("Edit", onCancel: {}, onDone: {})).height >= Target.minimum)
        #expect(size(CollapsibleSectionLabel("Done", count: 3, isExpanded: .constant(true))).height >= Target.minimum)
    }

    /// An error message adds a line under the field; without one the field is only the field.
    @Test func aFieldErrorAddsALine() {
        let plain = size(TextField("Amount", text: .constant("")).fieldSurface())
        let error = size(TextField("Amount", text: .constant("")).fieldSurface(error: "Must be more than zero."))
        #expect(error.height > plain.height)
    }

    /// Rows in a group are separated, not stacked edge to edge: three rows are taller than three bare rows by two
    /// hairlines.
    @Test func aRowGroupDrawsAHairlineBetweenRows() {
        let one = size(ListRow("A")).height
        let group = size(RowGroup { ListRow("A"); ListRow("B"); ListRow("C") }).height
        #expect(group == 3 * one + 2)
    }

    /// An overline adds a line above the title; a one-line title doesn't wrap.
    @Test func listRowOptions() {
        let plain = size(ListRow("Fix the sync")).height
        #expect(size(ListRow("Fix the sync").overline("MOR-412")).height > plain)
        let styled = Text(verbatim: "MOR-412  ") + Text(verbatim: "Today").foregroundStyle(ThemeColor.danger)
        #expect(size(ListRow("Fix the sync").overline(styled)).height == size(ListRow("Fix the sync").overline("MOR-412  Today")).height)
        let long = String(repeating: "A long issue title that wraps ", count: 4)
        #expect(size(ListRow(long).titleLineLimit(1)).height < size(ListRow(long)).height)
        #expect(size(ListRow("Fix the sync").done()).height == plain)
    }

    /// Every button in the stepper and the sheet header is a whole 44 pt target.
    @Test func smallButtonsAreWholeTargets() {
        let stepper = size(StepperControl(value: .constant(4)).fixedSize())
        #expect(stepper.width >= 2 * Target.minimum + StepperControl.segment)
        #expect(stepper.height >= StepperControl.height)
        for label in [SheetHeaderLabel(text: "Done", isDone: true, isEnabled: true), SheetHeaderLabel(text: "OK", isDone: false, isEnabled: true)] {
            let s = size(label.fixedSize())
            #expect(s.width >= Target.minimum && s.height >= Target.minimum)
        }
    }

    /// On iPhone, a regular chip is about 24 pt tall at the default text size (the Mac's caption is smaller), as docs/adopting.md says for 0.6.1.
    @Test func aRegularChipIsAbout24Tall() {
        #if os(iOS)
        let h = size(Chip("Today").fixedSize()).height
        #expect(h >= 22 && h <= 26, "\(h)")
        #endif
    }

    /// A row's trailing control keeps its own width: a long title wraps instead of squeezing the chip to "L…".
    @Test func aTrailingControlIsNotSqueezed() {
        let long = String(repeating: "A long pending change title ", count: 4)
        let chipWidth = size(Chip("Undecided").fixedSize()).width
        let row = size(ListRow(long, trailing: { Chip("Undecided") }), width: 320)
        #expect(row.width <= 320)
        #expect(size(ListRow("x", trailing: { Chip("Undecided") }).fixedSize()).width >= chipWidth)
    }

    /// In a Form, rows leave the padding to the form: a row is only as tall as its content or 44 pt.
    @Test func rowsInAListDropTheirPadding() {
        #expect(size(ListRow("Title").rowsInList()).height == Target.minimum)
        #expect(size(ListRow("Title")).height > size(ListRow("Title").rowsInList()).height - 1)
    }

    @Test func aStepperCanFormatItsValue() {
        let plain = size(StepperControl(value: .constant(90)).fixedSize()).width
        let formatted = size(StepperControl(value: .constant(90), format: { "\($0 / 60) min \($0 % 60) s" }).fixedSize()).width
        #expect(formatted > plain)
    }

    @Test func aRingIsItsSize() {
        #expect(size(ProgressRing(0.5)) == CGSize(width: ProgressRingMetrics.size, height: ProgressRingMetrics.size))
    }
}
