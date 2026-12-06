import SwiftUI

#if !os(watchOS)
// watchOS has no Menu or popover.

/// What a menu chip's style is given to draw: the parts of its label and its state. The menu itself is the system's.
public struct MenuChipStyleConfiguration {
    /// What the chip filters by: "Genre", "Sort".
    public let title: String
    /// The first chosen value while the filter is in use ("Fiction"), else nil.
    public let value: String?
    /// How many more values are chosen beyond `value`: the "+2".
    public let extraCount: Int
    public let systemImage: String?
    /// The chosen option's color, when one is chosen and options have one (`.optionColor`). Draw `mark` to show it.
    public let valueColor: Color?
    /// true while the filter narrows what is shown.
    public let isActive: Bool
    /// The symbol that says it opens a menu, from the look; nil for none.
    public let indicator: String?
    public let look: ControlLook
    /// true in a row of a `Form` or `List` (`.rowsInList()`): the row sets the height, so a style should add none.
    public let isInList: Bool

    /// The least height a style's label takes: the look's control height alone, none in a form row.
    public var minHeight: CGFloat? { isInList ? nil : look.height }

    /// The symbol, in the chosen option's color when there is one, or that color as a dot.
    public var mark: OptionMark { OptionMark(image: systemImage, color: valueColor) }

    /// What the chip says: the title when off; when on, the value and "+N" ("Fiction +2"), or the title where no
    /// value is given.
    public var summary: String {
        guard isActive, let value else { return title }
        return extraCount > 0 ? "\(value) +\(extraCount)" : value
    }
}

/// How a menu chip draws its label. Set one for a whole app or screen with `.menuChipStyle(_:)`; the chip keeps its
/// menu, its tap area and what it says to VoiceOver whatever the style draws.
@MainActor @preconcurrency
public protocol MenuChipStyle {
    associatedtype Body: View
    typealias Configuration = MenuChipStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

/// The default: the summary and the indicator on the theme's control surface (`ControlLook`).
public struct ThemedMenuChipStyle: MenuChipStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        MenuChipLabel(configuration: configuration)
    }
}

/// Only the title and value in the accent with a chevron, no ground: a menu inside a toolbar or a sentence.
public struct PlainMenuChipStyle: MenuChipStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.xs) {
            configuration.mark
            Text(configuration.summary).lineLimit(1)
            if let indicator = configuration.indicator { Image(systemName: indicator).imageScale(.small).fontWeight(.semibold) }
        }
        .modifier(RoleFont(style: .subheadline, weight: .semibold))
        .foregroundStyle(ThemeColor.accent)
        .frame(minHeight: configuration.minHeight)
    }
}

public extension MenuChipStyle where Self == ThemedMenuChipStyle {
    static var themed: ThemedMenuChipStyle { ThemedMenuChipStyle() }
}

public extension MenuChipStyle where Self == PlainMenuChipStyle {
    static var plain: PlainMenuChipStyle { PlainMenuChipStyle() }
}

struct MenuChipLabel: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let configuration: MenuChipStyleConfiguration

    var body: some View {
        HStack(spacing: Space.xs) {
            configuration.mark
            Text(configuration.summary)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                .monospacedDigit()
            if let indicator = configuration.indicator {
                Image(systemName: indicator).imageScale(.small).fontWeight(.semibold)
            }
        }
        .modifier(RoleFont(style: .subheadline, weight: configuration.isActive ? .semibold : .regular))
        .controlSurface(isActive: configuration.isActive)
    }
}

/// A chip that opens a menu: a filter you narrow by ("Genre", "Within 30 min"), a sort, a status. Pick one value or
/// several; the chip shows what is chosen ("Fiction +2") and lights up while it narrows what is shown. Put a row of
/// them in a `FilterBar`. The look comes from the theme's `controls`, a `.menuChipStyle(_:)`, or both.
///
/// ```swift
/// MenuChip("Genre", selection: $genres, options: Genre.allCases) { $0.name }        // several
/// MenuChip("Within", selection: $minutes, options: [10, 20, 30]) { "\($0) min" }     // one, or none
/// MenuChip("Status", value: status.name, isActive: status != .all) { …menu content… }
/// ```
public struct MenuChip<Content: View>: View {
    @Environment(\.menuChipStyle) private var style
    @Environment(\.controlLook) private var look
    @Environment(\.controlSize) private var controlSize
    @Environment(\.rowsInList) private var inList
    let title: String
    let value: String?
    let extraCount: Int
    var systemImage: String?
    /// The symbol came from the chosen option (`.optionImage`), so `.optionColor` may tint it.
    var imageFromOption = false
    var valueColor: Color?
    let isActive: Bool
    var trailingImage: String?
    var content: Content

    /// A chip with a menu of your own. `value` is what it shows while `isActive`.
    public init(_ title: String, systemImage: String? = nil, value: String? = nil, extraCount: Int = 0, isActive: Bool,
                @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.value = value
        self.extraCount = extraCount
        self.isActive = isActive
        self.content = content()
    }

    /// A chip with its own trailing symbol in place of the look's indicator: a sort's arrow.
    init(_ title: String, systemImage: String?, isActive: Bool, trailingImage: String, @ViewBuilder content: () -> Content) {
        self.init(title, systemImage: systemImage, isActive: isActive, content: content)
        self.trailingImage = trailingImage
    }

    var configuration: MenuChipStyleConfiguration {
        MenuChipStyleConfiguration(title: title, value: value, extraCount: extraCount, systemImage: systemImage,
                                   valueColor: valueColor, isActive: isActive, indicator: trailingImage ?? look.indicator.systemImage, look: look,
                                   isInList: inList)
    }

    public var body: some View {
        Menu {
            content
        } label: {
            Group {
                if let style { style.makeBody(configuration) } else { MenuChipLabel(configuration: configuration) }
            }
                .frame(minHeight: FilterChip.hitHeight(controlSize, inList: inList))
                .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.pressable)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(isActive ? configuration.summary : "Any")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

/// The text a menu chip reads for a chosen set: the first chosen value in the order of `options`, and how many more.
enum MenuChipSummary {
    static func of<Value: Hashable>(_ chosen: Set<Value>, in options: [Value], label: (Value) -> String) -> (String?, Int) {
        guard let first = options.first(where: chosen.contains) else { return (nil, 0) }
        return (label(first), chosen.count - 1)
    }
}

public extension MenuChip where Content == MenuChipOptions {
    /// Choose any number of `options`. The menu stays open while you tick (where the platform allows) and ends with
    /// "Clear" once something is chosen.
    init<Value: Hashable>(_ title: String, systemImage: String? = nil, selection: Binding<Set<Value>>, options: [Value],
                          label: @escaping (Value) -> String) {
        let (value, extra) = MenuChipSummary.of(selection.wrappedValue, in: options, label: label)
        self.init(title, systemImage: systemImage, value: value, extraCount: extra, isActive: !selection.wrappedValue.isEmpty) {
            MenuChipOptions(items: options.map { option in
                MenuChipOptions.Item(id: AnyHashable(option), value: AnyHashable(option), label: label(option),
                                     isOn: selection.wrappedValue.contains(option)) {
                    selection.wrappedValue.formSymmetricDifference([option])
                }
            }, keepsOpen: true, clear: selection.wrappedValue.isEmpty ? nil : { selection.wrappedValue = [] })
        }
    }

    /// Choose one of `options`, or none: `nil` is "any" and the chip is off. `noneLabel` names the item that clears it.
    init<Value: Hashable>(_ title: String, systemImage: String? = nil, selection: Binding<Value?>, options: [Value],
                          noneLabel: String = "Any", label: @escaping (Value) -> String) {
        let current = selection.wrappedValue
        self.init(title, systemImage: systemImage, value: current.map(label), isActive: current != nil) {
            MenuChipOptions(items: [MenuChipOptions.Item(id: AnyHashable("none"), value: nil, label: noneLabel, isOn: current == nil) {
                selection.wrappedValue = nil
            }] + options.map { option in
                MenuChipOptions.Item(id: AnyHashable(option), value: AnyHashable(option), label: label(option), isOn: current == option) {
                    selection.wrappedValue = option
                }
            }, keepsOpen: false, clear: nil)
        }
    }

    /// Choose one of `options`, always one: the chip is on whenever the choice isn't `resting` (a sort, a range with a
    /// default). The chip shows the choice, never the title, once it is on.
    init<Value: Hashable>(_ title: String, systemImage: String? = nil, selection: Binding<Value>, options: [Value],
                          resting: Value? = nil, label: @escaping (Value) -> String) {
        let current = selection.wrappedValue
        let active = resting.map { $0 != current } ?? false
        self.init(title, systemImage: systemImage, value: label(current), isActive: active) {
            MenuChipOptions(items: options.map { option in
                MenuChipOptions.Item(id: AnyHashable(option), value: AnyHashable(option), label: label(option), isOn: current == option) {
                    selection.wrappedValue = option
                }
            }, keepsOpen: false, clear: nil)
        }
    }
}

public extension MenuChip where Content == MenuChipOptions {
    /// A symbol beside each option in the menu, as `PickerRow` and `Dropdown` options carry one (a kind's icon). The
    /// chip shows the chosen option's symbol too, when one is chosen and the chip has no symbol of its own. `Value`
    /// is the options' type: `.optionImage { (kind: Kind) in kind.symbol }` where Swift can't tell.
    func optionImage<Value: Hashable>(_ image: @escaping (Value) -> String?) -> Self {
        var copy = self
        copy.content = content.withImages(image)
        if copy.systemImage == nil, isActive, let chosen = copy.content.chosenImage {
            copy.systemImage = chosen
            copy.imageFromOption = true
        }
        return copy
    }

    /// A color for each option in the menu: it tints the option's symbol, or shows as a dot where there is none (a
    /// label's color). The chip shows the chosen option's color too, unless it has a symbol of its own.
    func optionColor<Value: Hashable>(_ color: @escaping (Value) -> Color?) -> Self {
        var copy = self
        copy.content = content.withColors(color)
        if isActive, systemImage == nil || imageFromOption { copy.valueColor = copy.content.chosenColor }
        return copy
    }

    /// Items after the options and "Clear", such as `SettingsLink { Text("Manage Labels…") }`.
    func menuFooter<Footer: View>(@ViewBuilder _ footer: () -> Footer) -> Self {
        var copy = self
        copy.content.footer = AnyView(footer())
        return copy
    }
}

/// A menu's options with real checkmarks, as a menu chip draws them.
public struct MenuChipOptions: View {
    struct Item: Identifiable {
        let id: AnyHashable
        /// The option itself; nil for the item that clears the choice ("Any").
        var value: AnyHashable?
        let label: String
        var image: String?
        var color: Color?
        let isOn: Bool
        let action: () -> Void
    }

    var items: [Item]
    let keepsOpen: Bool
    let clear: (() -> Void)?
    var footer: AnyView?

    public var body: some View {
        ForEach(items) { item in
            if item.image != nil || item.color != nil {
                // A toggle draws the menu's own checkmark beside the option's mark; a button's label has room for one.
                Toggle(isOn: Binding(get: { item.isOn }, set: { _ in item.action() })) {
                    MenuOptionLabel(title: item.label, image: item.image, color: item.color)
                }
                #if os(iOS)
                .menuActionDismissBehavior(keepsOpen ? .disabled : .automatic)
                #endif
            } else {
                Button(action: item.action) {
                    if item.isOn { Label(item.label, systemImage: "checkmark") } else { Text(item.label) }
                }
                #if os(iOS)
                .menuActionDismissBehavior(keepsOpen ? .disabled : .automatic)
                #endif
                .accessibilityAddTraits(item.isOn ? .isSelected : [])
            }
        }
        if let clear {
            Divider()
            Button("Clear", role: .destructive, action: clear)
        }
        if let footer {
            Divider()
            footer
        }
    }

    /// The items with `color` on each option (not on "Any").
    func withColors<Value: Hashable>(_ color: (Value) -> Color?) -> MenuChipOptions {
        var copy = self
        copy.items = items.map { item in
            var item = item
            if let value = item.value?.base as? Value { item.color = color(value) }
            return item
        }
        return copy
    }

    /// The color of the one chosen option, when exactly one is chosen and it has a color.
    var chosenColor: Color? {
        let chosen = items.filter { $0.isOn && $0.value != nil }
        return chosen.count == 1 ? chosen[0].color : nil
    }

    /// The items with `image`'s symbol on each option (not on "Any").
    func withImages<Value: Hashable>(_ image: (Value) -> String?) -> MenuChipOptions {
        var copy = self
        copy.items = items.map { item in
            var item = item
            if let value = item.value?.base as? Value { item.image = image(value) }
            return item
        }
        return copy
    }

    /// The symbol of the one chosen option, when exactly one is chosen and it has a symbol.
    var chosenImage: String? {
        let chosen = items.filter { $0.isOn && $0.value != nil }
        return chosen.count == 1 ? chosen[0].image : nil
    }
}

struct AnyMenuChipStyle: @unchecked Sendable {
    private let make: @MainActor (MenuChipStyleConfiguration) -> AnyView
    @MainActor init<Style: MenuChipStyle>(_ style: Style) { make = { AnyView(style.makeBody(configuration: $0)) } }
    @MainActor func makeBody(_ configuration: MenuChipStyleConfiguration) -> AnyView { make(configuration) }
}

extension EnvironmentValues {
    @Entry var menuChipStyle: AnyMenuChipStyle?
}

public extension View {
    /// Draws every `MenuChip` (and `SortMenu` chip) below with `style`.
    func menuChipStyle<Style: MenuChipStyle>(_ style: Style) -> some View {
        environment(\.menuChipStyle, AnyMenuChipStyle(style))
    }
}
#endif
