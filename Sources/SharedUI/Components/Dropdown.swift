import SwiftUI

#if !os(watchOS)
// watchOS has no Menu or popover.

/// A group of options under a heading in a long list: "Suggested", "Bills", "Everyday".
public struct OptionSection<Value: Hashable>: Identifiable {
    public var title: String?
    public var options: [Value]
    public var id: String { title ?? "" }

    public init(_ title: String? = nil, options: [Value]) {
        self.title = title
        self.options = options
    }
}

/// What a dropdown's style is given to draw.
public struct DropdownStyleConfiguration {
    /// What is being chosen: "Status".
    public let title: String
    /// The chosen value's name: "In progress".
    public let value: String
    /// The chosen value's symbol, when options have one.
    public let valueImage: String?
    /// The chosen value's color, when options have one (`.optionColor`): draw `valueMark` to show both.
    public let valueColor: Color?
    /// The symbol that says it opens a menu.
    public let indicator: String?
    public let look: ControlLook
    /// true in a row of a `Form` or `List` (`.rowsInList()`): the row sets the height, so a style should add none.
    public let isInList: Bool

    /// The least height a style's label takes: the look's control height alone, none in a form row.
    public var minHeight: CGFloat? { isInList ? nil : look.height }

    /// The chosen value's symbol in its color, or its color as a dot: what the themed styles draw before the value.
    public var valueMark: OptionMark { OptionMark(image: valueImage, color: valueColor) }
}

/// How a dropdown draws its button. Set one with `.dropdownStyle(_:)`; the dropdown keeps its menu or list, its
/// target and what it says to VoiceOver.
@MainActor @preconcurrency
public protocol DropdownStyle {
    associatedtype Body: View
    typealias Configuration = DropdownStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

/// The default: the title dim and the value in the accent on the theme's control surface, with the indicator.
public struct ThemedDropdownStyle: DropdownStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s) {
            Text(configuration.title).foregroundStyle(ThemeColor.dim)
            HStack(spacing: Space.xs) {
                configuration.valueMark
                Text(configuration.value).fontWeight(.semibold)
                if let indicator = configuration.indicator { Image(systemName: indicator).imageScale(.small).fontWeight(.semibold) }
            }
            .foregroundStyle(ThemeColor.accent.onField)
        }
        .lineLimit(1)
        .modifier(RoleFont(style: .subheadline, weight: .regular))
        .controlSurface(isActive: false)
    }
}

/// Only the value in the accent with its indicator: a dropdown inside a sentence or beside a field.
public struct ValueOnlyDropdownStyle: DropdownStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.xs) {
            configuration.valueMark
            Text(configuration.value).fontWeight(.semibold).lineLimit(1)
            if let indicator = configuration.indicator { Image(systemName: indicator).imageScale(.small).fontWeight(.semibold) }
        }
        .modifier(RoleFont(style: .subheadline, weight: .regular))
        .foregroundStyle(ThemeColor.accent)
        .frame(minHeight: configuration.minHeight)
    }
}

/// The value's color alone, as a swatch: a color menu that leads a row (a category's color before its name). Drawn at
/// `size` with the line color around it, and tappable at the full 44 pt target however small it is drawn. The value's
/// name stays in VoiceOver. A value with no color draws a dim swatch; one with only a symbol draws the symbol.
public struct SwatchDropdownStyle: DropdownStyle {
    let size: CGFloat

    public init(size: CGFloat = 18) { self.size = size }

    public func makeBody(configuration: Configuration) -> some View {
        let inset = max(0, (Target.minimum - size) / 2)
        Group {
            if configuration.valueColor == nil, let image = configuration.valueImage {
                Image(systemName: image).foregroundStyle(ThemeColor.accent)
            } else {
                Circle()
                    .fill(configuration.valueColor.map { AnyShapeStyle($0) } ?? AnyShapeStyle(ThemeColor.dim))
                    .overlay { Circle().strokeBorder(ThemeColor.line, lineWidth: 0.5) }
            }
        }
        .frame(width: size, height: size)
        // Drawn small, tappable at the full target size, without taking that room in the layout.
        .padding(inset)
        .contentShape(.rect)
        .padding(-inset)
    }
}

public extension DropdownStyle where Self == SwatchDropdownStyle {
    static var swatch: SwatchDropdownStyle { SwatchDropdownStyle() }
    static func swatch(size: CGFloat) -> SwatchDropdownStyle { SwatchDropdownStyle(size: size) }
}

public extension DropdownStyle where Self == ThemedDropdownStyle {
    static var themed: ThemedDropdownStyle { ThemedDropdownStyle() }
}

public extension DropdownStyle where Self == ValueOnlyDropdownStyle {
    static var valueOnly: ValueOnlyDropdownStyle { ValueOnlyDropdownStyle() }
}

/// What a dropdown, a `PickerRow` and an `OptionList` share: the options, how they are named, and when a list
/// is long enough to search.
public struct OptionSource<Value: Hashable> {
    public var sections: [OptionSection<Value>]
    public var label: (Value) -> String
    public var image: ((Value) -> String?)?
    /// Each option's color: tints its symbol, or is drawn as a dot where it has none.
    public var color: ((Value) -> Color?)?
    /// The search field's placeholder in the long list; nil is "Search".
    public var searchPrompt: String?
    /// Items after the options: "Manage Labels…", "New category…". In a menu after a divider; in a long list in a bar
    /// under it.
    var footer: AnyView?

    public init(sections: [OptionSection<Value>], label: @escaping (Value) -> String, image: ((Value) -> String?)? = nil,
                color: ((Value) -> Color?)? = nil, searchPrompt: String? = nil) {
        self.sections = sections
        self.label = label
        self.image = image
        self.color = color
        self.searchPrompt = searchPrompt
    }

    /// The option's mark: its symbol, its color, both or neither.
    public func mark(_ option: Value) -> OptionMark { OptionMark(image: image?(option), color: color?(option)) }

    /// What the search field says: the caller's words, else "Search". Never built from the title, which can't be
    /// counted or made plural ("Search 12 place").
    public var prompt: String { searchPrompt ?? "Search" }

    /// Past this many options a dropdown opens a searchable `OptionList` instead of a menu.
    public static var searchThreshold: Int { 15 }

    public var all: [Value] { sections.flatMap(\.options) }
    public var isLong: Bool { all.count > Self.searchThreshold }

    /// The sections with only the options whose name contains `query` (ignoring case and accents), empty ones dropped.
    public func filtered(by query: String) -> [OptionSection<Value>] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return sections }
        return sections.compactMap { section in
            let kept = section.options.filter { label($0).localizedStandardContains(query) }
            return kept.isEmpty ? nil : OptionSection(section.title, options: kept)
        }
    }
}

/// A control that shows a chosen value and changes it: "Status  In progress ⌄". A short list opens a menu with real
/// checkmarks; a long one (more than 15, or when `searchable`) opens a searchable list: a popover on the Mac and iPad,
/// a sheet on iPhone. In a row of a settings card, use `PickerRow`.
///
/// ```swift
/// Dropdown("Status", selection: $status, options: Status.allCases) { $0.name }
///     .optionImage { $0.symbol }
/// Dropdown("Category", selection: $category, sections: categorySections) { $0.name }
/// ```
public struct Dropdown<Value: Hashable>: View {
    @Environment(\.dropdownStyle) private var style
    @Environment(\.controlLook) private var look
    @Environment(\.controlSize) private var controlSize
    @Environment(\.rowsInList) private var inList
    let title: String
    @Binding var selection: Value
    var source: OptionSource<Value>
    var searchable = false
    @State private var isPresented = false

    public init(_ title: String, selection: Binding<Value>, options: [Value], label: @escaping (Value) -> String) {
        self.title = title
        _selection = selection
        source = OptionSource(sections: [OptionSection(options: options)], label: label)
    }

    public init(_ title: String, selection: Binding<Value>, sections: [OptionSection<Value>], label: @escaping (Value) -> String) {
        self.title = title
        _selection = selection
        source = OptionSource(sections: sections, label: label)
    }

    /// A symbol before each option's name, and before the chosen value.
    public func optionImage(_ image: @escaping (Value) -> String?) -> Self {
        var copy = self
        copy.source.image = image
        return copy
    }

    /// A color for each option: it tints the option's symbol, or shows as a dot where there is none (a label's
    /// color). The chosen value shows it too.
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

    /// Items after the options, such as `SettingsLink { Text("Manage Labels…") }` or `Button("New category…") { … }`.
    public func menuFooter<Footer: View>(@ViewBuilder _ footer: () -> Footer) -> Self {
        var copy = self
        copy.source.footer = AnyView(footer())
        return copy
    }

    var configuration: DropdownStyleConfiguration {
        DropdownStyleConfiguration(title: title, value: source.label(selection), valueImage: source.image?(selection),
                                   valueColor: source.color?(selection),
                                   indicator: (look.indicator == .none ? ControlLook.Indicator.none : .upDown).systemImage,
                                   look: look, isInList: inList)
    }

    private var label: some View {
        Group {
            if let style { style.makeBody(configuration) } else { ThemedDropdownStyle().makeBody(configuration: configuration) }
        }
        // In a Form or List (`.rowsInList()`) the row is the target, so the dropdown adds no 44 pt of its own.
        .frame(minHeight: FilterChip.hitHeight(controlSize, inList: inList))
        .contentShape(Rectangle())
    }

    public var body: some View {
        Group {
            if searchable || source.isLong {
                Button { isPresented = true } label: { label }
                    .buttonStyle(.pressable)
                    .popover(isPresented: $isPresented) {
                        OptionList(title, selection: $selection, source: source)
                    }
            } else {
                Menu {
                    OptionMenu(title: title, selection: $selection, source: source)
                    if let footer = source.footer {
                        Divider()
                        footer
                    }
                } label: { label }
                    .menuStyle(.button)
                    .buttonStyle(.pressable)
                    .menuIndicator(.hidden)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(source.label(selection))
    }
}

/// A menu's options as an inline picker, so the system draws real checkmarks; sections keep their headings.
struct OptionMenu<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let source: OptionSource<Value>

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(source.sections) { section in
                Section(section.title ?? "") {
                    ForEach(section.options, id: \.self) { option in
                        MenuOptionLabel(title: source.label(option), image: source.image?(option), color: source.color?(option))
                            .tag(option)
                    }
                }
            }
        }
        .pickerStyle(.inline)
    }
}

/// A long list of options to search and pick from: a search field, the options under their headings, and a
/// checkmark on each chosen one. With one value, picking closes it; with a set, each tap ticks or unticks and Done
/// closes it. A `Dropdown`, `PickerRow` or `MultiPickerRow` with a long list opens one; present it yourself in a
/// popover or sheet for a picker of your own.
public struct OptionList<Value: Hashable>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.sheetHasHeader) private var sheetHasHeader
    let title: String
    let source: OptionSource<Value>
    let isChosen: (Value) -> Bool
    let pick: (Value) -> Void
    /// One value: picking closes the list. A set: it stays open.
    let closesOnPick: Bool
    @State private var query = ""

    /// Pick one. `searchPrompt` is the search field's placeholder ("Search 40 categories"); nil is "Search".
    public init(_ title: String, selection: Binding<Value>, sections: [OptionSection<Value>], searchPrompt: String? = nil,
                label: @escaping (Value) -> String, image: ((Value) -> String?)? = nil, color: ((Value) -> Color?)? = nil) {
        self.init(title, selection: selection,
                  source: OptionSource(sections: sections, label: label, image: image, color: color, searchPrompt: searchPrompt))
    }

    /// Pick any number: each tap ticks or unticks an option, and the list stays open.
    public init(_ title: String, selection: Binding<Set<Value>>, sections: [OptionSection<Value>], searchPrompt: String? = nil,
                label: @escaping (Value) -> String, image: ((Value) -> String?)? = nil, color: ((Value) -> Color?)? = nil) {
        self.init(title, selection: selection,
                  source: OptionSource(sections: sections, label: label, image: image, color: color, searchPrompt: searchPrompt))
    }

    init(_ title: String, selection: Binding<Value>, source: OptionSource<Value>) {
        self.title = title
        self.source = source
        isChosen = { $0 == selection.wrappedValue }
        pick = { selection.wrappedValue = $0 }
        closesOnPick = true
    }

    init(_ title: String, selection: Binding<Set<Value>>, source: OptionSource<Value>) {
        self.title = title
        self.source = source
        isChosen = { selection.wrappedValue.contains($0) }
        pick = { selection.wrappedValue.formSymmetricDifference([$0]) }
        closesOnPick = false
    }

    public var body: some View {
        let sections = source.filtered(by: query)
        VStack(spacing: 0) {
            #if os(iOS)
            if UIDevice.current.userInterfaceIdiom == .phone, !sheetHasHeader {
                SheetHeader(title, onCancel: { dismiss() }, onDone: { dismiss() })
            }
            #endif
            SearchField(source.prompt, text: $query)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.s)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.options, id: \.self) { option in row(option) }
                        } header: {
                            if let heading = section.title {
                                SectionLabel(heading, count: section.options.count)
                                    .padding(.horizontal, Space.l)
                                    .padding(.top, Space.m)
                                    .padding(.bottom, Space.xs)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(ThemeColor.bar)
                            }
                        }
                    }
                    if sections.isEmpty {
                        EmptyState("No matches", systemImage: "magnifyingglass", message: "Nothing is named “\(query)”.")
                            .padding(.top, Space.xl)
                    }
                }
                .padding(.bottom, Space.s)
            }
            if let footer = source.footer {
                HStack(spacing: Space.l) {
                    footer
                    Spacer(minLength: 0)
                }
                .buttonStyle(.pressable)
                .textRole(.callout, weight: .semibold)
                .foregroundStyle(ThemeColor.accent)
                .padding(.horizontal, Space.l)
                .frame(minHeight: OptionList.rowHeight)
                .overlay(alignment: .top) { Rectangle().fill(ThemeColor.line).frame(height: 1) }
            }
        }
        .background(ThemeColor.bar)
        #if os(macOS)
        .frame(width: 300, height: 380)
        #else
        .frame(minWidth: 320, idealHeight: 440)
        .presentationDetents([.medium, .large])
        #endif
    }

    private func row(_ option: Value) -> some View {
        let chosen = isChosen(option)
        let mark = source.mark(option)
        return Button {
            pick(option)
            if closesOnPick { dismiss() }
        } label: {
            HStack(spacing: Space.s) {
                if !mark.isEmpty {
                    mark.foregroundStyle(ThemeColor.dim).frame(width: 20)
                }
                Text(source.label(option))
                    .textRole(.callout, weight: chosen ? .semibold : .regular)
                    .foregroundStyle(ThemeColor.text)
                Spacer(minLength: Space.s)
                if chosen {
                    Image(systemName: "checkmark").textRole(.footnote, weight: .semibold).foregroundStyle(ThemeColor.accent)
                }
            }
            .padding(.horizontal, Space.l)
            .frame(minHeight: OptionList.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    /// A row's height: 44 pt where fingers tap, 28 on the Mac.
    static var rowHeight: CGFloat {
        #if os(macOS)
        28
        #else
        Target.minimum
        #endif
    }
}

struct AnyDropdownStyle: @unchecked Sendable {
    private let make: @MainActor (DropdownStyleConfiguration) -> AnyView
    @MainActor init<Style: DropdownStyle>(_ style: Style) { make = { AnyView(style.makeBody(configuration: $0)) } }
    @MainActor func makeBody(_ configuration: DropdownStyleConfiguration) -> AnyView { make(configuration) }
}

extension EnvironmentValues {
    @Entry var dropdownStyle: AnyDropdownStyle?
    /// The sheet this sits in already draws a header (a `PopoverRow`'s on iPhone), so an `OptionList` adds none.
    @Entry var sheetHasHeader = false
}

public extension View {
    /// Draws every `Dropdown` below with `style`.
    func dropdownStyle<Style: DropdownStyle>(_ style: Style) -> some View {
        environment(\.dropdownStyle, AnyDropdownStyle(style))
    }
}
#endif
