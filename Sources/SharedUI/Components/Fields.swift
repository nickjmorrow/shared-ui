import SwiftUI

public extension View {
    /// Draws a `TextField` (or a vertical one, for a note) as the theme's field: the field color, a 1 pt line-colored
    /// outline, `Radius.control` corners, at least 44 pt tall, `Space.m` padding. With an `error`, the outline is
    /// the danger color and the message sits under the field with a symbol, read by VoiceOver with the field.
    ///
    /// ```swift
    /// TextField("Amount", text: $amount).fieldSurface(error: amount.isEmpty ? nil : "Amount must be greater than zero.")
    /// ```
    /// `isFocused` (the app's own focus state) draws the outline in the accent while the field is being edited.
    func fieldSurface(error: String? = nil, isFocused: Bool = false) -> some View { modifier(FieldSurface(error: error, isFocused: isFocused)) }
}

struct FieldSurface: ViewModifier {
    let error: String?
    var isFocused = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        VStack(alignment: .leading, spacing: Space.xs) {
            content
                .textRole(.callout)
                .foregroundStyle(ThemeColor.text)
                .tint(ThemeColor.accent)
                .textFieldStyle(.plain)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.s)
                .frame(maxWidth: .infinity, minHeight: Target.minimum, alignment: .leading)
                .background(ThemeColor.field, in: shape)
                .overlay { shape.strokeBorder(FieldSurface.outline(error: error, isFocused: isFocused), lineWidth: 1).allowsHitTesting(false) }
                .accessibilityHint(error ?? "")
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .textRole(.caption)
                    .foregroundStyle(ThemeColor.danger)
                    .accessibilityHidden(true)
            }
        }
    }

    /// The outline: danger with an error, else the accent while editing, else the line color.
    static func outline(error: String?, isFocused: Bool) -> ThemeColor {
        error != nil ? ThemeColor.danger : isFocused ? ThemeColor.accent : ThemeColor.line
    }
}

/// A search box: a magnifying glass, the text, and a clear button once there is text. Drawn as `fieldSurface()`.
/// For a whole screen's search in a `NavigationStack`, the system's `.searchable` is still the right tool.
public struct SearchField: View {
    let prompt: String
    @Binding var text: String

    public init(_ prompt: String, text: Binding<String>) {
        self.prompt = prompt
        _text = text
    }

    public var body: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "magnifyingglass").foregroundStyle(ThemeColor.dim).accessibilityHidden(true)
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(ThemeColor.dim))
                // Set on the field itself: on the Mac the surface's style alone left the text sitting high (Grimoire).
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(ThemeColor.faint)
                        .frame(minWidth: Target.minimum, minHeight: Target.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, -Space.s)
                .padding(.trailing, -Space.m)
                .accessibilityLabel("Clear search")
            }
        }
        .fieldSurface()
    }
}

/// A text field that grows with its text, for a note: at least `minLines` lines, at most `maxLines`.
public struct NoteField: View {
    let prompt: String
    let minLines: Int
    let maxLines: Int
    @Binding var text: String

    public init(_ prompt: String, text: Binding<String>, minLines: Int = 3, maxLines: Int = 10) {
        self.prompt = prompt
        _text = text
        self.minLines = minLines
        self.maxLines = max(minLines, maxLines)
    }

    public var body: some View {
        TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(ThemeColor.dim), axis: .vertical)
            .lineLimit(minLines...maxLines)
            .fieldSurface()
    }
}

/// A row with a number you step up and down: the title (and an optional line under it) at the start, and a
/// − value + control at the end on the field color. Each button is a 44 pt target; VoiceOver adjusts the value by
/// swiping up and down.
public struct StepperRow: View {
    let title: String
    let subtitle: String?
    let range: ClosedRange<Int>
    let step: Int
    let format: ((Int) -> String)?
    @Binding var value: Int

    /// `format` shows the value as something other than a bare number: `{ DisplayFormat.duration(seconds: $0) }`.
    public init(_ title: String, subtitle: String? = nil, value: Binding<Int>, in range: ClosedRange<Int> = 0...999, step: Int = 1,
                format: ((Int) -> String)? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.format = format
        _value = value
        self.range = range
        self.step = step
    }

    /// What VoiceOver reads for the value: the formatted text, else the number.
    static func spoken(_ value: Int, format: ((Int) -> String)?) -> String {
        format?(value) ?? value.formatted()
    }

    public var body: some View {
        RowFrame(isSelected: false) {
            RowText(title: title, subtitle: subtitle)
            Spacer(minLength: Space.s)
            StepperControl(value: $value, in: range, step: step, format: format)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(StepperRow.spoken(value, format: format))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }
}

/// The − value + control on its own, for a row an app lays out itself.
public struct StepperControl: View {
    let range: ClosedRange<Int>
    let step: Int
    let format: ((Int) -> String)?
    @Binding var value: Int

    public init(value: Binding<Int>, in range: ClosedRange<Int> = 0...999, step: Int = 1, format: ((Int) -> String)? = nil) {
        self.format = format
        _value = value
        self.range = range
        self.step = step
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
        HStack(spacing: 0) {
            button("minus", label: "Decrease", enabled: value > range.lowerBound) { value = max(range.lowerBound, value - step) }
            Rectangle().fill(ThemeColor.line).frame(width: 1, height: StepperControl.height)
            (format.map { Text($0(value)) } ?? Text(value, format: .number))
                .textRole(.figureSecondary, weight: .semibold)
                .foregroundStyle(ThemeColor.text)
                .frame(minWidth: StepperControl.segment)
                .padding(.horizontal, Space.xs)
                .contentTransition(.numericText(value: Double(value)))
                .animation(Motion.press, value: value)
            Rectangle().fill(ThemeColor.line).frame(width: 1, height: StepperControl.height)
            button("plus", label: "Increase", enabled: value < range.upperBound) { value = min(range.upperBound, value + step) }
        }
        .frame(height: StepperControl.height)
        .background(ThemeColor.field, in: shape)
        .overlay { shape.strokeBorder(ThemeColor.line, lineWidth: 1).allowsHitTesting(false) }
        .sensoryFeedback(.selection, trigger: value)
    }

    private func button(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .textRole(.callout, weight: .semibold)
                .foregroundStyle(enabled ? AnyShapeStyle(ThemeColor.accent.onField) : AnyShapeStyle(ThemeColor.faint))
                .frame(width: Target.minimum, height: Target.minimum)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(!enabled)
        .frame(height: StepperControl.height)
        .accessibilityLabel(label)
    }

    /// The drawn height (the buttons' tap areas are 44 pt tall), and the value's least width. The − and + are each
    /// 44 pt wide, wider than the sheet's 36, so each is a whole target.
    public static let height: CGFloat = 32
    public static let segment: CGFloat = 36
}

#if !os(watchOS)
/// watchOS has no compact date picker and no Menu.
/// A row with a date at its end in the system's compact date picker, tinted with the accent.
public struct DateRow: View {
    let title: String
    let components: DatePickerComponents
    let range: ClosedRange<Date>?
    @Binding var date: Date

    /// `in:` limits the dates you can pick: `in: start...Date.now`.
    public init(_ title: String, date: Binding<Date>, in range: ClosedRange<Date>? = nil, components: DatePickerComponents = .date) {
        self.title = title
        _date = date
        self.range = range
        self.components = components
    }

    public var body: some View {
        RowFrame(isSelected: false) {
            Group {
                if let range {
                    DatePicker(selection: $date, in: range, displayedComponents: components) { RowText(title: title, subtitle: nil) }
                } else {
                    DatePicker(selection: $date, displayedComponents: components) { RowText(title: title, subtitle: nil) }
                }
            }
            .datePickerStyle(.compact)
            .tint(ThemeColor.accent)
        }
    }
}

/// A row that picks one value: the title at the start, the chosen value in the accent with an up-and-down chevron at
/// the end. A short list opens a menu with real checkmarks; a long one (more than 15 options, `sections`, or
/// `.searchable()`) opens a searchable `OptionList`. `.optionImage` puts a symbol before each option and the value,
/// `.optionColor` tints it or draws a dot; `.keyHint("S")` draws a key cap after the title on the Mac, for a row a
/// key opens; `.menuFooter { … }` adds items after the options. For several values use `MultiPickerRow`; for a
/// picker of the app's own (a calendar) use `PopoverRow`.
public struct PickerRow<Value: Hashable>: View {
    let title: String
    var source: OptionSource<Value>
    var searchable = false
    var keyHint: String?
    var compact = false
    @Binding var selection: Value
    @State private var isPresented = false

    public init(_ title: String, selection: Binding<Value>, options: [Value], name: @escaping (Value) -> String) {
        self.title = title
        _selection = selection
        source = OptionSource(sections: [OptionSection(options: options)], label: name)
    }

    public init(_ title: String, selection: Binding<Value>, sections: [OptionSection<Value>], name: @escaping (Value) -> String) {
        self.title = title
        _selection = selection
        source = OptionSource(sections: sections, label: name)
    }

    /// A symbol before each option's name and before the chosen value: a status glyph.
    public func optionImage(_ image: @escaping (Value) -> String?) -> Self {
        var copy = self
        copy.source.image = image
        return copy
    }

    /// A color for each option: it tints the option's symbol, or shows as a dot where there is none (a label's color).
    public func optionColor(_ color: @escaping (Value) -> Color?) -> Self {
        var copy = self
        copy.source.color = color
        return copy
    }

    /// Opens the searchable list however few the options.
    public func searchable(_ searchable: Bool = true) -> Self {
        var copy = self
        copy.searchable = searchable
        return copy
    }

    /// The long list's search placeholder: "Search 40 categories". Without one it says "Search".
    public func searchPrompt(_ prompt: String) -> Self {
        var copy = self
        copy.source.searchPrompt = prompt
        return copy
    }

    /// A key cap after the title on the Mac ("S" for Status), for a row the app opens with that key. Drawn only;
    /// the app binds the key.
    public func keyHint(_ key: String?) -> Self {
        var copy = self
        copy.keyHint = key
        return copy
    }

    /// Items after the options, such as `SettingsLink { Text("Manage Labels…") }`.
    public func menuFooter<Footer: View>(@ViewBuilder _ footer: () -> Footer) -> Self {
        var copy = self
        copy.source.footer = AnyView(footer())
        return copy
    }

    /// The title and value in the footnote size: a secondary setting that hangs under a main row (a calendar's
    /// coloring under its switch). The row keeps its 44 pt target.
    public func compact(_ compact: Bool = true) -> Self {
        var copy = self
        copy.compact = compact
        return copy
    }

    private var rowLabel: some View {
        ValueRowLabel(title: title, keyHint: keyHint, value: source.label(selection), mark: source.mark(selection),
                      compact: compact)
    }

    public var body: some View {
        Group {
            if searchable || source.isLong {
                Button { isPresented = true } label: { rowLabel }
                    .popover(isPresented: $isPresented) { OptionList(title, selection: $selection, source: source) }
            } else {
                Menu {
                    OptionMenu(title: title, selection: $selection, source: source)
                    if let footer = source.footer {
                        Divider()
                        footer
                    }
                } label: { rowLabel }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(source.label(selection))
    }
}

/// A row that picks any number of values: "Labels  Bug +2 ⌃⌄", or "None" in the faint color when nothing is picked.
/// The menu ticks options and stays open where the platform allows; a long list opens a searchable `OptionList` that
/// ticks too. It takes the same `.optionImage`, `.optionColor`, `.searchable()`, `.searchPrompt`, `.keyHint` and
/// `.menuFooter` as `PickerRow`.
///
/// ```swift
/// MultiPickerRow("Labels", selection: $labelIDs, options: labels.map(\.id)) { model.label($0)?.name ?? "" }
///     .optionColor { model.label($0)?.color }
///     .menuFooter { SettingsLink { Text("Manage Labels…") } }
/// ```
public struct MultiPickerRow<Value: Hashable>: View {
    let title: String
    let noneLabel: String
    var source: OptionSource<Value>
    var searchable = false
    var keyHint: String?
    @Binding var selection: Set<Value>
    @State private var isPresented = false

    /// `noneLabel` is what the row says when nothing is picked.
    public init(_ title: String, selection: Binding<Set<Value>>, options: [Value], noneLabel: String = "None",
                name: @escaping (Value) -> String) {
        self.init(title, selection: selection, sections: [OptionSection(options: options)], noneLabel: noneLabel, name: name)
    }

    public init(_ title: String, selection: Binding<Set<Value>>, sections: [OptionSection<Value>], noneLabel: String = "None",
                name: @escaping (Value) -> String) {
        self.title = title
        self.noneLabel = noneLabel
        _selection = selection
        source = OptionSource(sections: sections, label: name)
    }

    public func optionImage(_ image: @escaping (Value) -> String?) -> Self {
        var copy = self
        copy.source.image = image
        return copy
    }

    public func optionColor(_ color: @escaping (Value) -> Color?) -> Self {
        var copy = self
        copy.source.color = color
        return copy
    }

    public func searchable(_ searchable: Bool = true) -> Self {
        var copy = self
        copy.searchable = searchable
        return copy
    }

    public func searchPrompt(_ prompt: String) -> Self {
        var copy = self
        copy.source.searchPrompt = prompt
        return copy
    }

    public func keyHint(_ key: String?) -> Self {
        var copy = self
        copy.keyHint = key
        return copy
    }

    public func menuFooter<Footer: View>(@ViewBuilder _ footer: () -> Footer) -> Self {
        var copy = self
        copy.source.footer = AnyView(footer())
        return copy
    }

    /// The chosen options in the list's order.
    var chosen: [Value] { source.all.filter(selection.contains) }

    /// What the row shows: "None", "Bug", "Bug +2".
    var summary: String {
        let (first, extra) = MenuChipSummary.of(selection, in: source.all, label: source.label)
        guard let first else { return noneLabel }
        return extra > 0 ? "\(first) +\(extra)" : first
    }

    /// One chosen option shows its mark; several show none (a row of dots says less than the names).
    var mark: OptionMark? { chosen.count == 1 ? source.mark(chosen[0]) : nil }

    private var rowLabel: some View {
        ValueRowLabel(title: title, keyHint: keyHint, value: summary, mark: mark, isEmpty: selection.isEmpty)
    }

    public var body: some View {
        Group {
            if searchable || source.isLong {
                Button { isPresented = true } label: { rowLabel }
                    .popover(isPresented: $isPresented) { OptionList(title, selection: $selection, source: source) }
            } else {
                Menu {
                    ForEach(source.sections) { section in
                        Section(section.title ?? "") {
                            ForEach(section.options, id: \.self) { option in
                                Toggle(isOn: Binding { selection.contains(option) } set: { _ in
                                    selection.formSymmetricDifference([option])
                                }) {
                                    MenuOptionLabel(title: source.label(option), image: source.image?(option), color: source.color?(option))
                                }
                                #if os(iOS)
                                .menuActionDismissBehavior(.disabled)
                                #endif
                            }
                        }
                    }
                    if let footer = source.footer {
                        Divider()
                        footer
                    }
                } label: { rowLabel }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(selection.isEmpty ? noneLabel : chosen.map(source.label).formatted(.list(type: .and)))
    }
}

/// A row that opens a picker of the app's own: a calendar with quick dates, a list of issues to pick a parent from.
/// It looks like a `PickerRow` (the value in the accent with an up-and-down chevron, "None" in the faint color when
/// there is no value) and opens `content` in a popover on the Mac and iPad. On iPhone it is a sheet (set explicitly)
/// with the row's title and Done over the content, fitted to the content's height (`.sheetDetents` to choose
/// others); the content's own detents and adaptation don't apply. Pass `isPresented` to
/// open it from a key as well; `.keyHint("D")` draws the key's cap on the Mac.
///
/// ```swift
/// PopoverRow("Due date", value: issue.dueDate.map(Format.due)) { DuePopover(issue: issue) }
///     .valueTint(isOverdue ? ThemeColor.danger : nil)
///     .keyHint("D")
/// ```
public struct PopoverRow<Content: View>: View {
    let title: String
    let value: String?
    let placeholder: String
    var tint: ThemeColor?
    var image: String?
    var keyHint: String?
    var detents: Set<PresentationDetent>?
    let external: Binding<Bool>?
    let content: Content
    @State private var isOpen = false

    /// `value` nil shows `placeholder` in the faint color.
    public init(_ title: String, value: String?, placeholder: String = "None", isPresented: Binding<Bool>? = nil,
                @ViewBuilder content: () -> Content) {
        self.title = title
        self.value = value
        self.placeholder = placeholder
        external = isPresented
        self.content = content()
    }

    /// The value's color in place of the accent: the danger color for an overdue date. nil keeps the accent.
    public func valueTint(_ tint: ThemeColor?) -> Self {
        var copy = self
        copy.tint = tint
        return copy
    }

    /// The heights the iPhone sheet offers, in place of one fitted to the content: `[.medium, .large]` for a long
    /// list. The Mac and iPad show a popover and ignore it.
    public func sheetDetents(_ detents: Set<PresentationDetent>) -> Self {
        var copy = self
        copy.detents = detents
        return copy
    }

    /// A symbol before the value.
    public func valueImage(_ image: String?) -> Self {
        var copy = self
        copy.image = image
        return copy
    }

    public func keyHint(_ key: String?) -> Self {
        var copy = self
        copy.keyHint = key
        return copy
    }

    var presented: Binding<Bool> { external ?? $isOpen }

    public var body: some View {
        Button { presented.wrappedValue = true } label: {
            ValueRowLabel(title: title, keyHint: keyHint, value: value ?? placeholder, mark: OptionMark(image: image, color: nil),
                          isEmpty: value == nil, tint: tint)
        }
        .buttonStyle(.pressable)
        .popover(isPresented: presented) {
            PopoverRowSheet(title: title, isPresented: presented, detents: detents) { content }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? placeholder)
    }
}

/// What a `PopoverRow` opens. A popover on the Mac and iPad, as the content is (SwiftUI makes it a sheet in a narrow
/// iPad split view). On iPhone a sheet, set here rather
/// than left to SwiftUI's default: the row's title with Done over the content, and a detent fitted to the content's
/// own height, so a short picker isn't a full-height sheet; content taller than the screen scrolls. `detents` replaces the fitted
/// height. These are set outside the content, so they win over any the content sets itself.
struct PopoverRowSheet<Content: View>: View {
    /// The sheet's height for content this tall: the header, the content and a margin under it.
    static func detent(content: CGFloat) -> CGFloat { Target.minimum + Space.s + content + Space.l }

    let title: String
    @Binding var isPresented: Bool
    var detents: Set<PresentationDetent>?
    @ViewBuilder let content: Content
    @State private var height: CGFloat = 0

    /// The detents the sheet offers: the caller's, else one fitted to the content once it is measured (medium for
    /// the first layout, before it is).
    var resolvedDetents: Set<PresentationDetent> {
        if let detents { return detents }
        return height > 0 ? [.height(Self.detent(content: height))] : [.medium]
    }

    var body: some View {
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            VStack(spacing: 0) {
                PopoverRowSheetHeader(title: title) { isPresented = false }
                // A scroll view offers the content its own height, which the detent fits; content taller than the
                // screen scrolls under the header instead of being cut off.
                ScrollView {
                    content
                        .environment(\.sheetHasHeader, true)
                        .frame(maxWidth: .infinity)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background(ThemeColor.bar)
            .presentationDetents(resolvedDetents)
            .presentationDragIndicator(.visible)
            .presentationCompactAdaptation(.sheet)
        } else {
            // iPad: SwiftUI's popover (a sheet in a narrow split view).
            content
        }
        #else
        content
        #endif
    }
}

#if os(iOS)
/// A sheet's top line with only Done: the row's title in the middle, Done at the end.
struct PopoverRowSheetHeader: View {
    let title: String
    let done: () -> Void
    var body: some View {
        ZStack {
            Text(title).textRole(.headline).foregroundStyle(ThemeColor.text).lineLimit(1)
                .padding(.horizontal, Target.minimum * 2)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Spacer()
                Button(action: done) { SheetHeaderLabel(text: "Done", isDone: true, isEnabled: true) }
                    .buttonStyle(.plain)
            }
        }
        .frame(minHeight: Target.minimum)
        .padding(.horizontal, Space.l)
        .padding(.top, Space.s)
    }
}
#endif

/// The label PickerRow, MultiPickerRow and PopoverRow share: the title (and a key cap on the Mac), then the value
/// with its mark and the up-and-down chevron in the accent, or the empty value in the faint color.
struct ValueRowLabel: View {
    let title: String
    let keyHint: String?
    let value: String
    var mark: OptionMark?
    var isEmpty = false
    var tint: ThemeColor?
    var compact = false

    var body: some View {
        RowFrame(isSelected: false) {
            HStack(spacing: Space.s) {
                RowText(title: title, subtitle: nil, titleRole: compact ? .footnote : .callout)
                #if os(macOS)
                if let keyHint { KeyCap(keyHint) }
                #endif
            }
            Spacer(minLength: Space.s)
            HStack(spacing: Space.xs) {
                if let mark, !mark.isEmpty, !isEmpty { mark }
                Text(value).textRole(compact ? .footnote : .callout, weight: isEmpty ? .regular : .semibold).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down").textRole(.caption, weight: .semibold)
            }
            .foregroundStyle(isEmpty ? ThemeColor.faint : (tint ?? ThemeColor.accent))
        }
    }
}

/// A key drawn as a small cap: a hint that a key does this, beside a row or in a toolbar.
public struct KeyCap: View {
    let key: String
    public init(_ key: String) { self.key = key }
    public var body: some View {
        Text(key)
            .textRole(.fine, weight: .semibold)
            .monospaced()
            .foregroundStyle(ThemeColor.dim)
            .padding(.horizontal, Space.xs)
            .frame(minWidth: 18, minHeight: 18)
            .background(ThemeColor.field, in: RoundedRectangle(cornerRadius: Radius.xs, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.xs, style: .continuous).strokeBorder(ThemeColor.line, lineWidth: 1) }
            .accessibilityHidden(true)
    }
}

public extension PickerRow where Value: CustomStringConvertible {
    init(_ title: String, selection: Binding<Value>, options: [Value]) {
        self.init(title, selection: selection, options: options) { $0.description }
    }
}

#Preview("Fields") {
    @Previewable @State var name = "Morning espresso beans"
    @Previewable @State var query = ""
    @Previewable @State var note = "Dial in 18 g dose, 36 g yield in 29 seconds."
    @Previewable @State var amount = "-12.50"
    @Previewable @State var sets = 4
    @Previewable @State var due = Date()
    @Previewable @State var sort = "Recently edited"
    ScrollView {
        VStack(alignment: .leading, spacing: Space.m) {
            TextField("Name", text: $name).fieldSurface()
            SearchField("Search notes, recipes, tasks…", text: $query)
            NoteField("Note", text: $note)
            TextField("Amount", text: $amount).fieldSurface(error: "Amount must be greater than zero.")
            RowGroup {
                StepperRow("Target sets", subtitle: "\(sets) sets", value: $sets, in: 1...10)
                DateRow("Due date", date: $due)
                PickerRow("Sort order", selection: $sort, options: ["Recently edited", "Title", "Created"])
            }
        }
        .padding(Space.l)
    }
    .background(ThemeColor.background)
    .sharedTheme(.midnightSun)
}
#endif
