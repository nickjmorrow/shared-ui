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
/// color with an arrow when they are. Tapping it sorts by it, then flips the direction.
public struct ColumnHeader: View {
    let title: String
    let isSorted: Bool
    let ascending: Bool
    let alignment: Alignment
    let action: (() -> Void)?

    public init(_ title: String, isSorted: Bool = false, ascending: Bool = true, alignment: Alignment = .leading,
                action: (() -> Void)? = nil) {
        self.title = title
        self.isSorted = isSorted
        self.ascending = ascending
        self.alignment = alignment
        self.action = action
    }

    private var label: some View {
        HStack(spacing: Space.xs) {
            Text(title).lineLimit(1)
            if isSorted { Image(systemName: ascending ? "arrow.up" : "arrow.down").imageScale(.small) }
        }
        .textRole(.columnHeader)
        .foregroundStyle(isSorted ? ThemeColor.text : ThemeColor.dim)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: alignment)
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

    private var box: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
        return ZStack {
            shape.fill(isOn ? AnyShapeStyle(ThemeColor.accent) : AnyShapeStyle(ThemeColor.field))
            if isOn {
                Image(systemName: "checkmark").textRole(.fine, weight: .bold).foregroundStyle(ThemeColor.onAccent)
            } else {
                shape.strokeBorder(ThemeColor.line, lineWidth: 1)
            }
        }
        .frame(width: CheckBox.size, height: CheckBox.size)
    }

    public var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: Space.s) {
                box
                if let title {
                    Text(title).textRole(.callout).foregroundStyle(ThemeColor.text)
                }
            }
            .frame(minWidth: SelectionBar<EmptyView>.hit, minHeight: SelectionBar<EmptyView>.hit,
                   alignment: title == nil ? .center : .leading)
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
