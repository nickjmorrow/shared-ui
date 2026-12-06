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

    final class WidthBox { var width: CGFloat = 0 }

    /// Lays the view out at a width in a real hosting view, so geometry callbacks run.
    func laidOut(_ view: some View, width: CGFloat) {
        let root = view.sharedTheme(.midnightSun)
        #if os(macOS)
        let host = NSHostingView(rootView: root)
        host.frame = CGRect(x: 0, y: 0, width: width, height: 400)
        host.layoutSubtreeIfNeeded()
        #else
        let host = UIHostingController(rootView: root)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 400))
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        #endif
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
    /// A trailing chip keeps its whole width beside a title too long for the row, as laid out at 320 pt.
    @Test func aTrailingControlIsNotSqueezed() {
        let long = String(repeating: "A long pending change title ", count: 4)
        let chipWidth = size(Chip("Undecided").fixedSize()).width
        let box = WidthBox()
        laidOut(ListRow(long, trailing: { Chip("Undecided").onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { box.width = $0 } }), width: 320)
        #expect(box.width > 0, "the chip was never laid out")
        #expect(box.width >= chipWidth - 0.5, "chip drawn \(box.width) of \(chipWidth)")
    }

    /// In a Form, rows leave the padding to the form: the row loses exactly its own padding on each side.
    @Test func rowsInAListDropTheirPadding() {
        // The list sets the height: a row adds no 44 pt of its own, which would stack on the list's insets.
        #expect(size(ListRow("Title").rowsInList()).height < Target.minimum)
        #expect(size(ToggleRow("Title", isOn: .constant(true)).rowsInList()).height < Target.minimum)
        #expect(size(ToggleRow("Title", isOn: .constant(true))).height >= Target.minimum)
        let own = size(ListRow("Title", subtitle: "A line under it").fixedSize())
        let inList = size(ListRow("Title", subtitle: "A line under it").rowsInList().fixedSize())
        #expect(own.width - inList.width == 2 * Space.l, "\(own) vs \(inList)")
        #expect(own.height > inList.height)
    }

    /// ListRowFrame pads its content as a row does and is at least 44 pt tall.
    @Test func aBareRowFrameIsARow() {
        let s = size(ListRowFrame { Color.clear.frame(width: 10, height: 10) }.fixedSize())
        #expect(s.width == 10 + 2 * Space.l)
        #expect(s.height == Target.minimum)
    }

    @Test func aStepperCanFormatItsValue() {
        let format: (Int) -> String = { "\($0 / 60) min \($0 % 60) s" }
        let plain = size(StepperControl(value: .constant(90)).fixedSize()).width
        let formatted = size(StepperControl(value: .constant(90), format: format).fixedSize()).width
        #expect(formatted > plain)
        #expect(StepperRow.spoken(90, format: format) == "1 min 30 s")
        #expect(StepperRow.spoken(90, format: nil) == "90")
    }

    /// VoiceOver hears "Done" on a done row and the row's own value otherwise.
    @Test func aDoneRowSaysDone() {
        #expect(DoneValue.spoken(true) == "Done")
        #expect(DoneValue.spoken(false) == nil)
    }

    /// A field's outline: danger with an error (even while editing), the accent while editing, else the line.
    @Test func aFieldOutlinesFocusAndError() {
        #expect(FieldSurface.outline(error: nil, isFocused: false) == ThemeColor.line)
        #expect(FieldSurface.outline(error: nil, isFocused: true) == ThemeColor.accent)
        #expect(FieldSurface.outline(error: "Required", isFocused: true) == ThemeColor.danger)
    }

    #if !os(watchOS)
    @Test func aDateRowKeepsItsRange() {
        let range = Date(timeIntervalSince1970: 0)...Date(timeIntervalSince1970: 86400)
        #expect(DateRow("Day", date: .constant(range.lowerBound), in: range).range == range)
        #expect(DateRow("Day", date: .constant(.now)).range == nil)
    }
    #endif

    /// On the Mac, a stroked continuous capsule draws flat notches at both ends (seen in a hosted render, Practice's
    /// report). Every capsule in the package is circular unless it is only filled on the same line (`.fill(`,
    /// `.background(…, in:)`), so a capsule kept in a variable and stroked elsewhere can't slip past.
    @Test func noStrokedContinuousCapsules() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/SharedUI")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        for case let file as URL in files where file.pathExtension == "swift" {
            for (n, line) in try String(contentsOf: file, encoding: .utf8).split(separator: "\n").enumerated()
                where line.contains("Capsule(") && !line.contains("Capsule(style: .circular)") && !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                let fillOnly = (line.contains(".fill(") || line.contains(".background(")) && !line.contains("stroke")
                #expect(fillOnly, "\(file.lastPathComponent):\(n + 1): \(line)")
            }
        }
    }

    /// On a wide screen a notice's action sits beside its text, not on a line of its own (Tend's Mac notices);
    /// on a phone-width notice with longer text it goes under the message.
    @Test func aWideNoticeKeepsItsActionOnTheLine() {
        let plain = size(Notice("Job failed", message: "The lessons job stopped at 3:10."), width: 700).height
        let withAction = size(Notice("Job failed", message: "The lessons job stopped at 3:10.", actionTitle: "Ask Claude to fix") {}, width: 700).height
        #expect(withAction < plain + Space.l, "\(withAction) vs \(plain)")
        let long = "The lessons job stopped at 3:10 because the hub was unreachable for longer than its retry window."
        let narrow = size(Notice("Job failed", message: long, actionTitle: "Ask Claude to fix") {}, width: 320).height
        #expect(narrow >= size(Notice("Job failed", message: long), width: 320).height + Target.minimum - 1)
    }

    @Test func aRingIsItsSize() {
        #expect(size(ProgressRing(0.5)) == CGSize(width: ProgressRingMetrics.size, height: ProgressRingMetrics.size))
    }
}
