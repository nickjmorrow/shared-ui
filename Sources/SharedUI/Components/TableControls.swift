import SwiftUI

#if !os(watchOS)
/// watchOS has no Table.
public extension View {
    /// Draws a SwiftUI `Table` in the theme: the card color behind it in place of the system's, the accent for the
    /// selection, and alternate rows in the band tint where the theme's control look asks for stripes (the Mac).
    /// Header text and sort arrows stay the system's: they are the platform's and read as a table.
    func sharedTable() -> some View { modifier(SharedTableSurface()) }
}

struct SharedTableSurface: ViewModifier {
    @Environment(\.controlLook) private var look
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(ThemeColor.card.view)
            .tint(ThemeColor.accent)
            #if os(macOS)
            .alternatingRowBackgrounds(look.tableStripes ? .enabled : .disabled)
            #endif
    }
}
#endif

/// What a selection bar shows: how many are selected and the actions for them. "3 selected · Approve · Categorize ·
/// Delete", on the accent, over or above the rows it acts on. `onClear` puts an X that deselects everything.
///
/// ```swift
/// if !selection.isEmpty {
///     SelectionBar(count: selection.count, onClear: { selection = [] }) {
///         Button("Approve") { … }
///         Menu("Categorize") { … }
///         Button("Delete", systemImage: "trash", role: .destructive) { … }
///     }
/// }
/// ```
public struct SelectionBar<Actions: View>: View {
    @Environment(\.controlLook) private var look
    let count: Int
    let onClear: (() -> Void)?
    let actions: Actions

    public init(count: Int, onClear: (() -> Void)? = nil, @ViewBuilder actions: () -> Actions) {
        self.count = count
        self.onClear = onClear
        self.actions = actions()
    }

    /// What it says: "1 selected", "3 selected".
    static func title(_ count: Int) -> String { "\(count.formatted()) selected" }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: look.shape == .square ? Radius.xs : Radius.control, style: .continuous)
        HStack(spacing: Space.m) {
            if let onClear {
                Button(action: onClear) {
                    Image(systemName: "xmark").textRole(.footnote, weight: .semibold)
                        .frame(minWidth: SelectionBar.hit, minHeight: SelectionBar.hit)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Deselect all")
                .padding(.leading, -Space.s)
            }
            Text(Self.title(count)).textRole(.callout, weight: .semibold).monospacedDigit()
                .contentTransition(.numericText(value: Double(count)))
            Spacer(minLength: Space.s)
            HStack(spacing: Space.l) { actions }
                .buttonStyle(.pressable)
                #if !os(watchOS)
                .menuStyle(.button)
                #endif
                .textRole(.callout, weight: .semibold)
        }
        .foregroundStyle(ThemeColor.onAccent)
        .tint(ThemeColor.onAccent)
        .padding(.horizontal, Space.m)
        .frame(minHeight: SelectionBar.hit)
        .background(ThemeColor.accent, in: shape)
        .accessibilityElement(children: .contain)
    }

    static var hit: CGFloat {
        #if os(macOS)
        32
        #else
        Target.minimum
        #endif
    }
}

/// A column's name over rows a list draws itself (not a `Table`): dim when the rows aren't sorted by it; the text
/// color with an arrow when they are. Tapping it sorts by it, then flips the direction. By default it takes an equal
/// share of the row on one line; `.width(_:)` or `.minWidth(_:)` size it, and `.wraps()` lets a long name wrap. An
/// `AttributedString` title keeps its styling (a Markdown table's `**bold**` or `code` header).
public struct ColumnHeader: View {
    let text: Text
    let title: String
    let isSorted: Bool
    let ascending: Bool
    let alignment: Alignment
    let action: (() -> Void)?
    var width: CGFloat?
    var minWidth: CGFloat?
    var wraps = false

    public init(_ title: String, isSorted: Bool = false, ascending: Bool = true, alignment: Alignment = .leading,
                action: (() -> Void)? = nil) {
        text = Text(title)
        self.title = title
        self.isSorted = isSorted
        self.ascending = ascending
        self.alignment = alignment
        self.action = action
    }

    public init(_ title: AttributedString, isSorted: Bool = false, ascending: Bool = true, alignment: Alignment = .leading,
                action: (() -> Void)? = nil) {
        text = Text(title)
        self.title = String(title.characters)
        self.isSorted = isSorted
        self.ascending = ascending
        self.alignment = alignment
        self.action = action
    }

    /// A fixed width: a column of short values (an amount, a date) beside one that takes the rest.
    public func width(_ width: CGFloat?) -> Self {
        var copy = self
        copy.width = width
        return copy
    }

    /// At least this wide, taking a share of what is left.
    public func minWidth(_ width: CGFloat?) -> Self {
        var copy = self
        copy.minWidth = width
        return copy
    }

    /// A long name wraps onto more lines instead of being cut off.
    public func wraps(_ wraps: Bool = true) -> Self {
        var copy = self
        copy.wraps = wraps
        return copy
    }

    private var label: some View {
        HStack(spacing: Space.xs) {
            text.lineLimit(wraps ? nil : 1).fixedSize(horizontal: false, vertical: wraps)
            if isSorted { Image(systemName: ascending ? "arrow.up" : "arrow.down").imageScale(.small) }
        }
        .textRole(.columnHeader)
        .foregroundStyle(isSorted ? ThemeColor.text : ThemeColor.dim)
        .frame(width: width, alignment: alignment)
        .frame(minWidth: minWidth, maxWidth: width == nil ? .infinity : nil, minHeight: 28, alignment: alignment)
        .contentShape(Rectangle())
    }

    public var body: some View {
        if let action {
            Button(action: action) { label }
                .buttonStyle(.pressable)
                .accessibilityLabel(title)
                .accessibilityValue(isSorted ? (ascending ? "Sorted ascending" : "Sorted descending") : "")
                .accessibilityHint("Sorts by \(title.lowercased())")
        } else {
            label.accessibilityAddTraits(.isHeader)
        }
    }
}

/// The header line over list-drawn table rows: `ColumnHeader`s in a row with the screen's padding and a hairline under.
public struct ColumnHeaderRow<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        HStack(spacing: Space.m) { content }
            .padding(.horizontal, Space.l)
            .padding(.vertical, Space.xs)
            .overlay(alignment: .bottom) { Rectangle().fill(ThemeColor.line).frame(height: 1) }
            .accessibilityElement(children: .contain)
    }
}

/// The line under a table: how many rows, and an optional note at the end ("Updated just now").
public struct TableFooter: View {
    let count: String
    let note: String?
    public init(_ count: String, note: String? = nil) {
        self.count = count
        self.note = note
    }

    public var body: some View {
        HStack {
            Text(count).monospacedDigit()
            Spacer(minLength: Space.s)
            if let note { Text(note) }
        }
        .textRole(.footnote)
        .foregroundStyle(ThemeColor.dim)
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.s)
        .accessibilityElement(children: .combine)
    }
}

/// A square check box: a row's selection in a table, or an item ticked off where a circle would read as a to-do.
/// The accent with an `onAccent` check when on; a line-colored outline when off. A 44 pt target on iPhone.
/// `CheckBox("Lock", isOn:)` puts a word beside it that toggles it too, as a checkbox's label does, and the two are
/// one control to VoiceOver.
public struct CheckBox: View {
    @Binding var isOn: Bool
    let title: String?
    let label: String
    var fillsRow = false

    /// No word drawn; `label` is what VoiceOver reads: "Select The Glass Orchard".
    public init(isOn: Binding<Bool>, label: String) {
        _isOn = isOn
        title = nil
        self.label = label
    }

    /// `title` drawn beside the box, and tapping or clicking it toggles the box. VoiceOver reads `accessibilityLabel`
    /// when given ("Lock Rent's default"), else `title`.
    public init(_ title: String, isOn: Binding<Bool>, accessibilityLabel: String? = nil) {
        _isOn = isOn
        self.title = title
        label = accessibilityLabel ?? title
    }

    public static let size: CGFloat = 18

    /// The whole row toggles the box: the button spans the width it is offered, so a tap anywhere along a row of a
    /// checklist counts.
    public func fillsRow(_ fills: Bool = true) -> Self {
        var copy = self
        copy.fillsRow = fills
        return copy
    }

    public var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: Space.s) {
                CheckBoxMark(isOn: isOn)
                if let title {
                    Text(title).textRole(.callout).foregroundStyle(ThemeColor.text)
                }
            }
            .frame(minWidth: SelectionBar<EmptyView>.hit, maxWidth: fillsRow ? .infinity : nil,
                   minHeight: SelectionBar<EmptyView>.hit, alignment: title == nil && !fillsRow ? .center : .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "Selected" : "Not selected")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// What a check box's style is given.
public struct CheckBoxStyleConfiguration {
    public let isOn: Bool
}

/// How a `CheckBox` draws its box. Set one for an app or a screen with `.checkBoxStyle(_:)`. Draw the box alone: the
/// check box keeps its 44 pt target, its word and VoiceOver.
@MainActor @preconcurrency
public protocol CheckBoxStyle {
    associatedtype Body: View
    typealias Configuration = CheckBoxStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

/// The default: an 18 pt box with `Radius.xs` corners on the field color, filled with the accent and a tick when on.
/// Each part can be changed: `ThemedCheckBoxStyle(fill: .done, tick: ThemeColor.onDone, size: 20, cornerRadius:
/// Radius.small, emptyWhenOff: true)`, or `.done(size: 20)`, is a to-do's square tick at another size.
public struct ThemedCheckBoxStyle: CheckBoxStyle {
    let fill: ThemeColor
    let tick: OnStatus?
    let size: CGFloat
    let cornerRadius: CGFloat
    let emptyWhenOff: Bool
    let ring: ThemeColor
    let tickScale: CGFloat

    /// `tick` is the tick's color on the fill: nil is `onAccent`, `ThemeColor.onDone` on the done color.
    /// `emptyWhenOff` draws an unticked box as its ring alone, with nothing behind it, as a to-do's box is.
    /// `ring` is the unticked outline's color: `dim` by default, which reads at 3:1 against a card in every theme
    /// (`line` doesn't, so pass it only for a fainter box). `tickScale` is the tick's share of the box when it is sized to it (half by default).
    public init(fill: ThemeColor = ThemeColor.accent, tick: OnStatus? = nil, size: CGFloat = CheckBox.size,
                cornerRadius: CGFloat = Radius.xs, emptyWhenOff: Bool = false, ring: ThemeColor = ThemeColor.dim,
                tickScale: CGFloat = 0.5) {
        self.fill = fill
        self.tick = tick
        self.size = size
        self.cornerRadius = cornerRadius
        self.emptyWhenOff = emptyWhenOff
        self.ring = ring
        self.tickScale = tickScale
    }

    /// At the default size the box is drawn as before 0.7.5: a text-sized tick that follows Dynamic Type, switched
    /// without animation. At any other size, or with a tick color, the tick is half the box and the change animates:
    /// the ring gives way to the fill and the tick fades in growing from three quarters (`Motion.press`; a short
    /// fade under Reduce Motion).
    var tickIsSizedToBox: Bool { size != CheckBox.size || tick != nil || tickScale != 0.5 }

    public func makeBody(configuration: Configuration) -> some View {
        if tickIsSizedToBox { animated(configuration.isOn) } else { plain(configuration.isOn) }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius, style: .continuous) }
    private var tickColor: AnyShapeStyle { tick.map { AnyShapeStyle($0) } ?? AnyShapeStyle(ThemeColor.onAccent) }
    private var ringWidth: CGFloat { size > CheckBox.size ? CheckCircle.ringWidth : 1 }

    private func plain(_ isOn: Bool) -> some View {
        ZStack {
            shape.fill(isOn ? AnyShapeStyle(fill) : (emptyWhenOff ? AnyShapeStyle(Color.clear) : AnyShapeStyle(ThemeColor.field)))
            if isOn {
                Image(systemName: "checkmark").textRole(.fine, weight: .bold).foregroundStyle(tickColor)
            } else {
                shape.strokeBorder(ring, lineWidth: ringWidth)
            }
        }
        .frame(width: size, height: size)
    }

    private func animated(_ isOn: Bool) -> some View {
        ZStack {
            if !emptyWhenOff { shape.fill(ThemeColor.field) }
            shape.strokeBorder(ring, lineWidth: ringWidth).opacity(isOn ? 0 : 1)
            shape.fill(fill).opacity(isOn ? 1 : 0)
            Image(systemName: "checkmark").resizable().scaledToFit().fontWeight(.bold)
                .frame(width: size * tickScale, height: size * tickScale)
                .foregroundStyle(tickColor)
                .opacity(isOn ? 1 : 0)
                .scaleEffect(isOn ? 1 : 0.75)
        }
        .frame(width: size, height: size)
        .animate(Motion.press, value: isOn)
    }
}

public extension CheckBoxStyle where Self == ThemedCheckBoxStyle {
    static var themed: ThemedCheckBoxStyle { ThemedCheckBoxStyle() }
    /// A to-do's tick: `CheckCircle`'s size and ring, an empty box until ticked, then the done fill and tick
    /// fading in, in a square box (`Radius.small` corners).
    static var done: ThemedCheckBoxStyle { done(size: CheckCircle.size) }
    /// A to-do's tick at another size (a Mac list's 20 pt), ring color (`ThemeColor.dim` by default, an outline that
    /// reads at 3:1) or tick share (`14.0 / 22` for a bolder tick).
    static func done(size: CGFloat = CheckCircle.size, ring: ThemeColor = ThemeColor.dim,
                     tickScale: CGFloat = 0.5) -> ThemedCheckBoxStyle {
        ThemedCheckBoxStyle(fill: ThemeColor.done, tick: ThemeColor.onDone, size: size, cornerRadius: Radius.small,
                            emptyWhenOff: true, ring: ring, tickScale: tickScale)
    }
}

/// The box alone, in the check box style in force, for a row that is itself the button (a shopping list's tick).
/// A picture, not a control: put it inside a button, as `CheckBox` does.
public struct CheckBoxMark: View {
    @Environment(\.checkBoxStyle) private var style
    let isOn: Bool

    public init(isOn: Bool) { self.isOn = isOn }

    public var body: some View {
        Group {
            if let style { style.makeBody(CheckBoxStyleConfiguration(isOn: isOn)) } else {
                ThemedCheckBoxStyle().makeBody(configuration: CheckBoxStyleConfiguration(isOn: isOn))
            }
        }
        // The whole box takes the click, not only its drawn outline (on the Mac a click inside an empty box missed).
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }
}

struct AnyCheckBoxStyle: @unchecked Sendable {
    private let make: @MainActor (CheckBoxStyleConfiguration) -> AnyView
    @MainActor init<Style: CheckBoxStyle>(_ style: Style) { make = { AnyView(style.makeBody(configuration: $0)) } }
    @MainActor func makeBody(_ configuration: CheckBoxStyleConfiguration) -> AnyView { make(configuration) }
}

extension EnvironmentValues {
    @Entry var checkBoxStyle: AnyCheckBoxStyle?
}

public extension View {
    /// Draws every `CheckBox` and `CheckBoxMark` below with `style`.
    func checkBoxStyle<Style: CheckBoxStyle>(_ style: Style) -> some View {
        environment(\.checkBoxStyle, AnyCheckBoxStyle(style))
    }
}
