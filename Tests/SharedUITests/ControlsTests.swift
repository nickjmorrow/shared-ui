import SwiftUI
import Testing
@testable import SharedUI

/// The dropdowns, filters and table controls (0.7.0): the look a theme gives them, what they say, what they find,
/// and that an app's own style is the one drawn.
@MainActor
struct ControlsTests {
    var swatches: [(String, Swatch)] {
        SharedTheme.all.flatMap { theme in [("\(theme.name) dark", theme.dark)] + (theme.light.map { [("\(theme.name) light", $0)] } ?? []) }
    }

    func size(_ view: some View, theme: SharedTheme = .midnightSun, width: CGFloat = 390) -> CGSize {
        let root = view.sharedTheme(theme)
        #if os(macOS)
        return NSHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #else
        return UIHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #endif
    }

    func laidOut(_ view: some View, theme: SharedTheme = .midnightSun, width: CGFloat = 390) {
        let root = view.sharedTheme(theme)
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

    // MARK: The look

    @Test func eachActiveLookPaintsItsOwnWay() {
        func look(_ active: ControlLook.Active, _ resting: ControlLook.Resting = .filled) -> ControlLook {
            ControlLook(active: active, resting: resting)
        }
        #expect(ControlSurface.fill(isActive: true, isPressed: false, look: look(.solid)) == .accent)
        #expect(ControlSurface.ink(isActive: true, look: look(.solid)) == .onAccent)
        #expect(ControlSurface.ink(isActive: true, look: look(.soft)) == .accent)
        #expect(ControlSurface.outline(isActive: true, look: look(.outlined)) == .accent)
        #expect(ControlSurface.outline(isActive: true, look: look(.soft)) == nil)
        #expect(ControlSurface.fill(isActive: true, isPressed: false, look: look(.underline)) == nil)
        #expect(ControlSurface.fill(isActive: false, isPressed: false, look: look(.solid, .filled)) == .field)
        #expect(ControlSurface.fill(isActive: false, isPressed: false, look: look(.solid, .outlined)) == nil)
        #expect(ControlSurface.outline(isActive: false, look: look(.solid, .outlined)) == .line)
        #expect(ControlSurface.fill(isActive: false, isPressed: true, look: look(.solid, .plain)) == .raised)
        #expect(ControlSurface.ink(isActive: false, look: look(.solid)) == .text)
    }

    /// What a control's label is drawn in reads on what it sits on, in every theme: onAccent on the accent, the
    /// accent (nudged by `softInk`) on its own tint over any ground, the text on the field.
    @Test func controlLabelsReadInEveryTheme() {
        for (name, swatch) in swatches {
            // A solid control, a SelectionBar's text and a CheckBox's tick: onAccent on the accent.
            #expect(swatch.onAccent.contrast(with: swatch.accent) >= 4.5, "\(name): onAccent on the accent")
            for ground in [ColorRole.background, .bar, .card, .field] {
                let tint = swatch.accent.blended(over: swatch[ground], opacity: SoftTint.mark.opacity)
                let ink = swatch.softInk(swatch.accent, tint: .mark, over: [.background, .bar, .card, .field])
                #expect(ink.contrast(with: tint) >= 4.5, "\(name): soft control label on its tint over \(ground)")
            }
            #expect(swatch.text.contrast(with: swatch.field) >= 4.5, "\(name): resting control label")
        }
    }

    @Test func shapesRoundTheirOwnWay() {
        #expect(ControlLook.Shape.capsule.radius(height: 32) == 16)
        #expect(ControlLook.Shape.rounded.radius(height: 32) == Radius.control)
        #expect(ControlLook.Shape.rounded.radius(height: 12) == 4)
        for height: CGFloat in [22, 26, 28, 30, 32, 36] {
            #expect(ControlLook.Shape.rounded.radius(height: height) <= height * 0.35, "a rounded control isn't a capsule at \(height)")
        }
        #expect(ControlLook.Shape.square.radius(height: 32) == Radius.xs)
        #expect(ControlLook.Density.compact.height < ControlLook.Density.regular.height)
        #expect(ControlLook.Density.regular.height < ControlLook.Density.roomy.height)
    }

    /// The proof that one design restyles: the two themes on the controls sheet differ in every part.
    @Test func twoThemesDrawControlsDifferently() {
        let stacks = SharedTheme.stacks.controls, sprig = SharedTheme.sprig.controls
        #expect(stacks == .standard)
        #expect(stacks.shape != sprig.shape && stacks.density != sprig.density && stacks.active != sprig.active)
    }

    @Test func aViewCanOverrideTheThemesLook() {
        var values = EnvironmentValues()
        values.sharedTheme = .sprig
        #expect(values.controlLook.shape == .rounded)
        values.controlLook = .standard
        #expect(values.controlLook.shape == .capsule)
        values.controlLookOverride = nil
        values.sharedTheme = .stacks
        #expect(values.controlLook == .standard)
    }

    // MARK: Menu chip and sort

    @Test func aMenuChipSaysWhatIsChosen() {
        let (value, more) = MenuChipSummary.of(["Poetry", "Fiction", "Essays"], in: ["Fiction", "Essays", "Poetry", "History"]) { $0 }
        #expect(value == "Fiction" && more == 2)
        #expect(MenuChipSummary.of(Set<String>(), in: ["Fiction"]) { $0 } == (nil, 0))
        func config(_ value: String?, _ extra: Int, active: Bool) -> MenuChipStyleConfiguration {
            MenuChipStyleConfiguration(title: "Genre", value: value, extraCount: extra, systemImage: nil, valueColor: nil, isActive: active,
                                       indicator: nil, look: .standard, isInList: false)
        }
        #expect(config("Fiction", 2, active: true).summary == "Fiction +2")
        #expect(config("Fiction", 0, active: true).summary == "Fiction")
        #expect(config("Fiction", 2, active: false).summary == "Genre")
        #expect(config(nil, 0, active: true).summary == "Genre")
        #expect(SortMenu<String>.arrow(ascending: true) == "arrow.up" && SortMenu<String>.arrow(ascending: false) == "arrow.down")
    }

    /// An app's own `MenuChipStyle` is what draws the chip, and it is handed the chip's state.
    @Test func anAppsMenuChipStyleIsTheOneDrawn() {
        final class Seen { var configurations: [MenuChipStyleConfiguration] = [] }
        struct Recording: MenuChipStyle {
            let seen: Seen
            func makeBody(configuration: Configuration) -> some View {
                seen.configurations.append(configuration)
                return Text(configuration.summary)
            }
        }
        let seen = Seen()
        laidOut(VStack {
            MenuChip("Genre", value: "Fiction", extraCount: 1, isActive: true) { Button("Fiction") {} }
        }.menuChipStyle(Recording(seen: seen)), theme: .sprig)
        let last = seen.configurations.last
        #expect(last?.summary == "Fiction +1")
        #expect(last?.look.shape == .rounded, "the style is given the theme's look")
    }

    /// A chip is a whole target: 44 pt tall on iPhone, the Mac's control height there.
    @Test func aMenuChipIsATarget() {
        for theme in [SharedTheme.stacks, .sprig] {
            let chip = size(MenuChip("Genre", isActive: false) { Button("Fiction") {} }, theme: theme)
            #expect(chip.height >= FilterChip.hitHeight(.regular), "\(theme.name): \(chip.height)")
        }
    }

    // MARK: Dropdown and long lists

    @Test func aLongListFindsByNameAndDropsEmptyGroups() {
        let source = OptionSource(sections: [OptionSection("Bills", options: ["Rent", "Utilities"]),
                                             OptionSection("Everyday", options: ["Groceries", "Dining out", "Café"])],
                                  label: { $0 })
        #expect(source.filtered(by: "").count == 2)
        let found = source.filtered(by: "cafe")
        #expect(found.map(\.title) == ["Everyday"] && found.first?.options == ["Café"], "ignores case and accents")
        #expect(source.filtered(by: "  rent ").first?.options == ["Rent"])
        #expect(source.filtered(by: "zzz").isEmpty)
        #expect(!source.isLong)
        let long = OptionSource(sections: [OptionSection(options: Array(0...OptionSource<Int>.searchThreshold))], label: { "\($0)" })
        #expect(long.isLong, "past the threshold a dropdown searches")
    }

    /// The search field never builds its words from the title (Haunt saw "Search 12 place"): the caller's, else "Search".
    @Test func aLongListsSearchSaysWhatTheCallerGives() {
        let plain = OptionSource(sections: [OptionSection(options: ["Rent"])], label: { $0 })
        #expect(plain.prompt == "Search")
        let named = OptionSource(sections: [OptionSection(options: ["Rent"])], label: { $0 }, searchPrompt: "Search 12 places")
        #expect(named.prompt == "Search 12 places")
        let row = PickerRow("Place", selection: .constant("Rent"), options: ["Rent"]) { $0 }.searchPrompt("Search places")
        #expect(row.source.prompt == "Search places")
        let dropdown = Dropdown("Place", selection: .constant("Rent"), options: ["Rent"]) { $0 }.searchPrompt("Find a place")
        #expect(dropdown.source.prompt == "Find a place")
    }

    /// A menu chip's options carry a symbol, as PickerRow's do (Haunt's kinds), and the chip shows the chosen one's.
    @Test func menuChipOptionsCarrySymbols() {
        let symbol = ["Bar": "wineglass", "Cafe": "cup.and.saucer"]
        let one = MenuChip("Kind", selection: .constant(String?.some("Cafe")), options: ["Bar", "Cafe"]) { $0 }
            .optionImage { (kind: String) in symbol[kind] }
        #expect(one.content.items.map(\.image) == [nil, "wineglass", "cup.and.saucer"], "Any has none; each kind its own")
        #expect(one.systemImage == "cup.and.saucer")
        let none = MenuChip("Kind", selection: .constant(String?.none), options: ["Bar", "Cafe"]) { $0 }
            .optionImage { (kind: String) in symbol[kind] }
        #expect(none.systemImage == nil, "an off chip shows no option's symbol")
        let several = MenuChip("Kind", selection: .constant(Set(["Bar", "Cafe"])), options: ["Bar", "Cafe"]) { $0 }
            .optionImage { (kind: String) in symbol[kind] }
        #expect(several.systemImage == nil && several.content.items.allSatisfy { $0.image != nil })
        let own = MenuChip("Kind", systemImage: "mappin", selection: .constant(String?.some("Bar")), options: ["Bar"]) { $0 }
            .optionImage { (kind: String) in symbol[kind] }
        #expect(own.systemImage == "mappin", "the chip's own symbol stays")
    }

    @Test func aDropdownUsesItsStyle() {
        final class Seen { var value: String? }
        struct Recording: DropdownStyle {
            let seen: Seen
            func makeBody(configuration: Configuration) -> some View {
                seen.value = configuration.value
                return Text(configuration.value)
            }
        }
        let seen = Seen()
        laidOut(Dropdown("Status", selection: .constant("Reading"), options: ["Want", "Reading", "Read"]) { $0.uppercased() }
            .dropdownStyle(Recording(seen: seen)))
        #expect(seen.value == "READING")
    }

    // MARK: Tables, segments and layout

    /// The themed disclosure style folds its content away and back.
    @Test func aThemedDisclosureGroupFolds() {
        let open = size(DisclosureGroup("Warm-up", isExpanded: .constant(true)) { Color.clear.frame(height: 100) }
            .disclosureGroupStyle(.themed))
        let closed = size(DisclosureGroup("Warm-up", isExpanded: .constant(false)) { Color.clear.frame(height: 100) }
            .disclosureGroupStyle(.themed))
        #expect(closed.height >= Target.minimum && closed.height < Target.minimum + 1)
        #expect(open.height >= closed.height + 100)
    }

    @Test func aSelectionBarCounts() {
        #expect(SelectionBar<EmptyView>.title(1) == "1 selected")
        #expect(SelectionBar<EmptyView>.title(3) == "3 selected")
        #if !os(macOS)
        #expect(SelectionBar<EmptyView>.hit >= Target.minimum)
        #endif
    }

    @Test func aSegmentedPillTakesUpToTwelveAndScrollsPastFive() {
        #expect(SegmentedPill<Int>.optionCount.contains(6) && SegmentedPill<Int>.optionCount.contains(12))
        #expect(SegmentedPill<Int>.equalCount == 5)
    }

    @Test func aFlowLayoutWraps() {
        let flow = FlowLayout(spacing: 8, itemSpacing: 8)
        let rows = flow.rows([CGSize(width: 50, height: 20), CGSize(width: 50, height: 30), CGSize(width: 50, height: 20)], width: 120)
        #expect(rows.map(\.count) == [2, 1])
        #expect(flow.rows([CGSize(width: 300, height: 20)], width: 120).first?.first?.size.width == 120, "a wide item gets the row")
        let wrapped = size(FlowLayout { ForEach(0..<6) { _ in Color.clear.frame(width: 100, height: 20) } }, width: 230)
        #expect(abs(wrapped.height - 76) < 0.5, "\(wrapped)")
    }

    // MARK: 0.7.2, from Ledger's adoption

    /// Options carry a color: a dot alone (a label's color) or a tint on their symbol, in dropdowns, picker rows,
    /// option lists and menu chips, and the chosen value shows it.
    @Test func optionsCarryAColor() {
        let color = ["Red": Color.red, "Blue": Color.blue]
        let dropdown = Dropdown("Colour", selection: .constant("Red"), options: ["Red", "Blue"]) { $0 }.optionColor { color[$0] }
        #expect(dropdown.configuration.valueColor == .red)
        #expect(dropdown.configuration.valueMark.image == nil && dropdown.configuration.valueMark.color == .red, "a dot alone")
        let row = PickerRow("Colour", selection: .constant("Blue"), options: ["Red", "Blue"]) { $0 }
            .optionImage { _ in "tag.fill" }.optionColor { color[$0] }
        #expect(row.source.mark("Blue").image == "tag.fill" && row.source.mark("Blue").color == .blue, "a tinted symbol")
        #expect(OptionMark(image: nil, color: nil).isEmpty)
        // A menu shows a symbol in the label color, so a colored mark goes in as a bitmap.
        #expect(MenuMark.bitmap(image: nil, color: .red, scheme: .light, scale: 2) != nil)
        #expect(MenuMark.bitmap(image: "flag.fill", color: .red, scheme: .dark, scale: 2) != nil)

        let chip = MenuChip("Label", selection: .constant(Set(["Red"])), options: ["Red", "Blue"]) { $0 }
            .optionColor { (name: String) in color[name] }
        #expect(chip.content.items.map(\.color) == [.red, .blue])
        #expect(chip.configuration.valueColor == .red && chip.configuration.mark.color == .red)
        let tinted = MenuChip("Label", selection: .constant(String?.some("Blue")), options: ["Red", "Blue"]) { $0 }
            .optionImage { (_: String) in "tag" }.optionColor { (name: String) in color[name] }
        #expect(tinted.configuration.mark.image == "tag" && tinted.configuration.mark.color == .blue)
        #expect(tinted.content.items.first?.color == nil, "Any has no color")
        let own = MenuChip("Label", systemImage: "tag", selection: .constant(Set(["Red"])), options: ["Red"]) { $0 }
            .optionColor { (name: String) in color[name] }
        #expect(own.configuration.valueColor == nil, "the chip's own symbol keeps its color")
        let two = MenuChip("Label", selection: .constant(Set(["Red", "Blue"])), options: ["Red", "Blue"]) { $0 }
            .optionColor { (name: String) in color[name] }
        #expect(two.configuration.valueColor == nil, "several chosen: no one color")
    }

    /// A row picks several values: "None" when empty, the first in the list's order and "+N", one chosen value's
    /// mark, and a long list that ticks and stays open.
    @Test func aRowPicksSeveralValues() {
        let options = ["Bug", "Feature", "Docs"]
        let none = MultiPickerRow("Labels", selection: .constant(Set<String>()), options: options) { $0 }
        #expect(none.summary == "None" && none.mark == nil)
        let one = MultiPickerRow("Labels", selection: .constant(Set(["Feature"])), options: options) { $0 }
            .optionColor { $0 == "Feature" ? .green : nil }
        #expect(one.summary == "Feature" && one.mark?.color == .green)
        let three = MultiPickerRow("Labels", selection: .constant(Set(["Docs", "Bug", "Feature"])), options: options,
                                   noneLabel: "No labels") { $0 }
        #expect(three.summary == "Bug +2" && three.mark == nil)
        #expect(three.chosen == ["Bug", "Feature", "Docs"], "the list's order, not the set's")
        #expect(MultiPickerRow("Labels", selection: .constant(Set<String>()), options: options, noneLabel: "No labels") { $0 }
            .summary == "No labels")

        var picked: Set = ["Bug"]
        let binding = Binding { picked } set: { picked = $0 }
        let list = OptionList("Labels", selection: binding, sections: [OptionSection(options: options)]) { $0 }
        #expect(!list.closesOnPick && list.isChosen("Bug") && !list.isChosen("Docs"))
        list.pick("Docs")
        list.pick("Bug")
        #expect(picked == ["Docs"], "each pick ticks or unticks")
        let single = OptionList("Label", selection: .constant("Bug"), sections: [OptionSection(options: options)]) { $0 }
        #expect(single.closesOnPick && single.isChosen("Bug"))
    }

    /// Items after the options ("Manage Labels…") on every option picker.
    @Test func optionPickersTakeItemsAfterTheOptions() {
        let chip = MenuChip("Label", selection: .constant(Set<String>()), options: ["Bug"]) { $0 }
            .menuFooter { Button("Manage Labels…") {} }
        #expect(chip.content.footer != nil && chip.content.items.count == 1)
        #expect(MenuChip("Label", selection: .constant(Set<String>()), options: ["Bug"]) { $0 }.content.footer == nil)
        #expect(Dropdown("Label", selection: .constant("Bug"), options: ["Bug"]) { $0 }.menuFooter { Text("New…") }.source.footer != nil)
        #expect(PickerRow("Label", selection: .constant("Bug"), options: ["Bug"]) { $0 }.menuFooter { Text("New…") }.source.footer != nil)
        #expect(MultiPickerRow("Labels", selection: .constant(Set<String>()), options: ["Bug"]) { $0 }
            .menuFooter { Text("New…") }.source.footer != nil)
    }

    /// A row opens the app's own picker, from a tap or from the app's key, and rows draw a key cap.
    @Test func aRowOpensTheAppsOwnPicker() {
        var open = false
        let row = PopoverRow("Due date", value: nil, isPresented: Binding { open } set: { open = $0 }) { Text("Calendar") }
            .keyHint("D").valueTint(ThemeColor.danger)
        #expect(row.keyHint == "D" && row.tint == ThemeColor.danger && row.placeholder == "None")
        row.presented.wrappedValue = true
        #expect(open, "the app's binding opens it, so its key can")
        #expect(ListRow("Labels").keyHint("L").keyHint == "L")
    }

    /// In a Form or List a dropdown or menu chip adds no 44 pt of its own (Ledger's Settings rows on iPhone).
    @Test func controlsInAListAddNoHeight() {
        #expect(FilterChip.hitHeight(.regular, inList: true) == nil)
        #expect(FilterChip.hitHeight(.regular, inList: false) == FilterChip.hitHeight(.regular))
        #if os(iOS)
        #expect(FilterChip.hitHeight(.small, inList: false) == Target.minimum)
        #endif
        // Drawn: a dropdown and a menu chip under `.rowsInList()` are no taller than the control itself.
        let dropdown = Dropdown("Colour", selection: .constant("Teal"), options: ["Teal"]) { $0 }
        let chip = MenuChip("Label", selection: .constant(Set<String>()), options: ["Bug"]) { $0 }
        let look = ControlLook.standard
        for (alone, inList) in [(size(dropdown), size(dropdown.rowsInList())), (size(chip), size(chip.rowsInList()))] {
            #expect(inList.height <= look.height + 0.5, "in a list: \(inList)")
            #expect(alone.height >= FilterChip.hitHeight(.regular) - 0.5, "alone: \(alone)")
        }
    }

    /// In a toolbar (`.controlSize(.small)`) equal segments keep their own width instead of the toolbar's (Stacks).
    @Test func aToolbarPillKeepsItsSize() {
        let pill = SegmentedPill("View", selection: .constant("List"), options: ["Covers", "List"]) { $0 }
            .segmentImage(iconOnly: true) { $0 == "List" ? "list.bullet" : "square.grid.3x3" }
        let toolbar = size(pill.controlSize(.small), width: 1000)
        #expect(toolbar.width < 200, "\(toolbar)")
        let narrower = size(pill.controlSize(.small), width: 400)
        #expect(narrower.width == toolbar.width, "the same whatever it is offered: \(narrower) \(toolbar)")
        let row = size(pill, width: 1000)
        #expect(row.width == 1000, "outside a toolbar it still fills its row: \(row)")
    }

    /// A tick box with its word drawn beside it (Coinbox's "Lock"): the word is part of the one control, so clicking
    /// it toggles the box, and VoiceOver reads the caller's longer label when given.
    @Test func aCheckBoxCarriesItsWord() {
        let bare = CheckBox(isOn: .constant(false), label: "Select Rent")
        #expect(bare.title == nil && bare.label == "Select Rent")
        let worded = CheckBox("Lock", isOn: .constant(true), accessibilityLabel: "Lock Rent's default")
        #expect(worded.title == "Lock" && worded.label == "Lock Rent's default")
        #expect(CheckBox("Lock", isOn: .constant(true)).label == "Lock")
        let wide = size(worded)
        let small = size(bare)
        #expect(wide.width > small.width, "the word is inside the button's frame: \(wide) vs \(small)")
        var on = false
        let box = CheckBox("Lock", isOn: Binding { on } set: { on = $0 })
        box.isOn.toggle()
        #expect(on)
    }

    // MARK: 0.7.3, from Ledger's Settings label rows on iPhone (seen drawn in scripts/form-probe)

    /// Reads where a row would start its separator: the `listRowSeparatorLeading` guide its content reports.
    struct SeparatorGuide: Layout {
        let found: (CGFloat) -> Void
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            guard let row = subviews.first else { return .zero }
            // Read while sizing: a hosting controller with no window sizes but never places.
            found(row.dimensions(in: proposal)[.listRowSeparatorLeading])
            return row.sizeThatFits(proposal)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews.first?.place(at: bounds.origin, proposal: proposal)
        }
    }

    func separatorStart(_ row: some View) -> CGFloat {
        var start: CGFloat = .nan
        _ = size(SeparatorGuide(found: { start = $0 }).callAsFunction { row.frame(width: 358) }, theme: .stacks)
        return start
    }

    /// A row of a text field then a dropdown: the system starts its separator under the dropdown's value, halfway
    /// across (Ledger's label rows); `.separatorAtRowStart()` starts it at the row's start.
    @Test func aFormRowStartsItsSeparatorAtItsStart() {
        let row = HStack(spacing: Space.s) {
            TextField("Name", text: .constant("Bug"))
            Dropdown("Colour", selection: .constant("Teal"), options: ["Teal"]) { $0 }.dropdownStyle(.valueOnly)
        }
        #expect(separatorStart(row) > 100, "without it, under the dropdown: \(separatorStart(row))")
        #expect(separatorStart(row.separatorAtRowStart()) == 0)
    }

    /// In a form row a value-only dropdown or plain menu chip is as tall as its text, not the look's control height,
    /// so the row is as tall as the form's own (it was 10 pt taller on iPhone).
    @Test func aValueOnlyControlInAFormIsAsTallAsItsText() {
        let look = ControlLook.standard
        let dropdown = Dropdown("Colour", selection: .constant("Teal"), options: ["Teal"]) { $0 }.dropdownStyle(.valueOnly)
        let chip = MenuChip("Label", selection: .constant(Set<String>()), options: ["Bug"]) { $0 }.menuChipStyle(.plain)
        for control in [AnyView(dropdown), AnyView(chip)] {
            let inForm = size(control.rowsInList())
            #expect(inForm.height < look.height - 4, "in a form: \(inForm)")
            #expect(size(control).height >= look.height - 0.5, "elsewhere it keeps the control height")
        }
        #expect(Dropdown("C", selection: .constant("T"), options: ["T"]) { $0 }.configuration.minHeight == look.height)
    }

    /// A popover row's iPhone sheet fits its content (a short due picker is no longer full height) unless the row
    /// asks for other heights.
    @Test func aPopoverRowSheetFitsItsContent() {
        let fitted = PopoverRowSheet(title: "Due date", isPresented: .constant(true)) { Text("Today") }
        #expect(fitted.resolvedDetents == [.medium], "before it is measured")
        #expect(PopoverRowSheet<Text>.detent(content: 100) == Target.minimum + Space.s + 100 + Space.l)
        let chosen = PopoverRowSheet(title: "Parent", isPresented: .constant(true), detents: [.large]) { Text("List") }
        #expect(chosen.resolvedDetents == [.large])
        let row = PopoverRow("Parent", value: nil) { Text("List") }.sheetDetents([.medium, .large])
        #expect(row.detents == [.medium, .large])
    }

    // MARK: 0.7.5, from Tend, Sprig and Almanac

    /// A filter bar on a screen that already has gutters sets `.filterBarGutter(0)` instead of a negative padding
    /// (Tend), and the gutter reaches a style of the app's own.
    @Test func aFilterBarsGutterCanBeTurnedOff() {
        let bar = FilterBar { FilterChip("Open", isOn: false) {} }
        #expect(bar.configuration.gutter == Space.l)
        // At its own width, the bar is the chip plus a gutter at each end.
        let padded = size(bar.filterBarStyle(.wrapping).fixedSize())
        let flush = size(bar.filterBarStyle(.wrapping).filterBarGutter(0).fixedSize())
        #expect(abs(padded.width - flush.width - 2 * Space.l) < 0.5, "\(padded) \(flush)")
    }

    /// The wrapping style shows every chip, on more lines when they don't fit (Sprig's topics), where the themed
    /// style keeps one scrolling line.
    @Test func aWrappingFilterBarShowsEveryChip() {
        let bar = FilterBar {
            ForEach(0..<12) { FilterChip("Topic \($0)", isOn: false) {} }
        }
        let wrapped = size(bar.filterBarStyle(.wrapping), width: 320)
        let scrolling = size(bar, width: 320)
        #expect(wrapped.height > scrolling.height * 2, "wrapped \(wrapped), scrolling \(scrolling)")
        #expect(wrapped.width <= 320.5)
    }

    /// The swatch style draws the value's color alone, small, and takes no more width than the swatch (Almanac's
    /// category color), while its tap target is the full 44 pt.
    @Test func aSwatchDropdownIsItsColorAlone() {
        let dropdown = Dropdown("Color", selection: .constant("Teal"), options: ["Teal", "Gold"]) { $0 }
            .optionColor { $0 == "Teal" ? .teal : .yellow }
        let swatch = size(dropdown.dropdownStyle(.swatch))
        #expect(abs(swatch.width - 18) < 0.5, "as wide as the swatch: \(swatch)")
        #expect(swatch.height <= Target.minimum + 0.5, "no taller than a tap target: \(swatch)")
        #expect(abs(size(dropdown.dropdownStyle(.swatch).rowsInList()).height - 18) < 0.5, "in a form, the swatch alone")
        let small = size(dropdown.dropdownStyle(.swatch(size: 12)))
        #expect(abs(small.width - 12) < 0.5, "\(small)")
        #expect(size(dropdown.dropdownStyle(.valueOnly)).width > swatch.width, "the others draw the name")
    }

    /// A toggle row can lead with a mark (Almanac's calendar color), and a picker row can be compact, in the
    /// footnote size, for a setting that hangs under a main row.
    @Test func rowsTakeALeadingMarkAndACompactSize() {
        let plain = size(ToggleRow("Work", isOn: .constant(true)))
        let marked = size(ToggleRow("Work", subtitle: "nick@example.com", isOn: .constant(true)) {
            OptionMark(image: nil, color: .blue)
        })
        #expect(marked.height >= plain.height)
        let row = PickerRow("Coloring", selection: .constant("Auto"), options: ["Auto", "Keep"]) { $0 }
        #expect(!row.compact && row.compact().compact)
        let regular = size(row.rowsInList())
        let compact = size(row.compact().rowsInList())
        #expect(compact.height < regular.height, "compact \(compact), regular \(regular)")
    }

    /// Cauldron's square done tick is a check box style, and a check box can take its whole row.
    @Test func aCheckBoxTakesAStyleAndItsRow() {
        let box = CheckBox("Milk", isOn: .constant(true))
        #expect(abs(size(CheckBoxMark(isOn: true)).width - CheckBox.size) < 0.5)
        #expect(abs(size(CheckBoxMark(isOn: true).checkBoxStyle(.done)).width - CheckCircle.size) < 0.5)
        #expect(abs(size(CheckBoxMark(isOn: false).checkBoxStyle(ThemedCheckBoxStyle(size: 30))).width - 30) < 0.5)
        #expect(size(box, width: 390).width < 200, "on its own it is as wide as its word")
        #expect(abs(size(box.fillsRow(), width: 390).width - 390) < 0.5, "filling its row")
    }

    /// In a list, a folding section keeps its rows as rows of their own (Cauldron's supplements).
    @Test func aDisclosureSectionFoldsItsRows() {
        let open = size(List { DisclosureSection("Others", count: 2, isExpanded: .constant(true)) { Text("A"); Text("B") } }
            .frame(height: 400))
        #expect(open.height > 0)
        let section = DisclosureSection("Others", isExpanded: .constant(false)) { Text("A") }
        #expect(section.title == "Others" && !section.isExpanded)
    }

    /// A pill given one option, or more than twelve (a list known only at run time), draws a dropdown instead of
    /// stopping the app (Practice).
    @Test func aPillOutsideItsRangeIsADropdown() {
        let pill = { (n: Int) in SegmentedPill("Column", selection: .constant(0), options: Array(0..<n)) { "C\($0)" } }
        #expect(pill(1).fallsBackToDropdown && pill(13).fallsBackToDropdown)
        #expect(!pill(2).fallsBackToDropdown && !pill(12).fallsBackToDropdown)
        #expect(size(pill(20)).height > 0)
    }

    /// A column header can be sized, wrap, and keep a Markdown title's styling (Practice's tables).
    @Test func aColumnHeaderTakesAWidthAndWraps() throws {
        #expect(abs(size(ColumnHeader("Amount").width(80)).width - 80) < 0.5)
        #expect(size(ColumnHeader("Amount").minWidth(120), width: 100).width >= 119.5)
        let long = "Average minutes practised per session"
        // Narrow enough that the wrapped name is taller than the header's 28 pt minimum (Mac caption text is 10 pt).
        let oneLine = size(ColumnHeader(long), width: 60)
        let wrapped = size(ColumnHeader(long).wraps(), width: 60)
        #expect(wrapped.height > oneLine.height, "\(wrapped) \(oneLine)")
        let styled = ColumnHeader(try AttributedString(markdown: "**Key** time"))
        #expect(styled.title == "Key time")
    }

    /// The default box is drawn as before 0.7.5; the done style and other sizes size their tick to the box.
    @Test func aCheckBoxsDefaultTickIsUnchanged() {
        #expect(!ThemedCheckBoxStyle().tickIsSizedToBox)
        #expect(ThemedCheckBoxStyle.done.tickIsSizedToBox && ThemedCheckBoxStyle.done(size: 20).size == 20)
        #expect(ThemedCheckBoxStyle.done(size: 20).tick == ThemeColor.onDone)
        // A to-do's box is empty until ticked, as Cauldron's design B draws it; the default box keeps the field color.
        #expect(ThemedCheckBoxStyle.done.emptyWhenOff && ThemedCheckBoxStyle.done(size: 20).emptyWhenOff)
        #expect(!ThemedCheckBoxStyle().emptyWhenOff)
        // Cauldron's design B: a 14-of-22 tick. Since 0.7.9 every box's unticked ring is dim, which reads at 3:1.
        let designB = ThemedCheckBoxStyle.done(tickScale: 14.0 / 22)
        #expect(designB.ring == ThemeColor.dim && designB.tickScale == 14.0 / 22 && designB.size == CheckCircle.size)
        #expect(ThemedCheckBoxStyle.done.ring == ThemeColor.dim && ThemedCheckBoxStyle.done.tickScale == 0.5)
        #expect(ThemedCheckBoxStyle().ring == ThemeColor.dim && !ThemedCheckBoxStyle().tickIsSizedToBox)
        #expect(ThemedCheckBoxStyle(ring: ThemeColor.line).ring == ThemeColor.line)
        // The ring sits on a card (a to-do's circle, an empty done box) or on the field color (the default box).
        for theme in SharedTheme.all {
            for swatch in [theme.dark] + (theme.light.map { [$0] } ?? []) {
                #expect(swatch[.dim].contrast(with: swatch[.card]) >= 3, "\(theme.name): a dim ring reads on a card")
                #expect(swatch[.dim].contrast(with: swatch[.field]) >= 3, "\(theme.name): a dim ring reads on a field")
            }
        }
    }

    /// A toggle row's leading mark is drawn before its title, and a pill out of range draws a dropdown's button.
    @Test func leadingMarksAndFallbacksDraw() {
        let plain = size(ToggleRow("Work", isOn: .constant(true)).fixedSize())
        let marked = size(ToggleRow("Work", isOn: .constant(true)) { OptionMark(image: nil, color: .blue) }.fixedSize())
        #expect(marked.width >= plain.width + OptionMark.swatch, "\(marked) \(plain)")
        let one = SegmentedPill("Column", selection: .constant(0), options: [0]) { "C\($0)" }
        let dropdown = Dropdown("Column", selection: .constant(0), options: [0]) { "C\($0)" }
        #expect(size(one.fixedSize()) == size(dropdown.fixedSize()))
    }
}
