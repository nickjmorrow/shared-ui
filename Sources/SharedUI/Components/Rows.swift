import SwiftUI

/// One row of a group: a title, an optional line under it, and an optional value, chevron or control at the end,
/// at least 44 pt tall with `Space.m` × `Space.l` padding. Put rows in a `RowGroup`, which draws the card and the
/// hairlines between them. Inside a `Form` or `List`, put `.rowsInList()` on it so rows take the list's insets.
///
/// ```swift
/// RowGroup {
///     ListRow("Groceries budget", value: "$420.00")
///     ListRow("Reading goals", value: "24 books", chevron: true)
///     ListRow("Row with a tile", subtitle: "30 pt tinted square") { IconTile(systemImage: "book", tone: .info) }
/// }
/// ```
///
/// Pass `leading:` or `trailing:` by name: with only one of them a bare trailing closure is ambiguous.
///
/// A selected row (a sidebar's current item, a picked option) is drawn on the raised color.
public struct ListRow<Leading: View, Trailing: View>: View {
    let title: String
    let subtitle: String?
    let value: String?
    let chevron: Bool
    let isSelected: Bool
    let leading: Leading
    let trailing: Trailing
    var overline: Text?
    var isDone = false
    var titleLines = 2
    var keyHint: String?

    public init(_ title: String, subtitle: String? = nil, value: String? = nil, chevron: Bool = false, isSelected: Bool = false,
                @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.value = value
        self.chevron = chevron
        self.isSelected = isSelected
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        RowFrame(isSelected: isSelected) {
            leading
            RowText(title: title, subtitle: subtitle, isDone: isDone, overline: overline, titleLines: titleLines)
            #if os(macOS)
            if let keyHint { KeyCap(keyHint) }
            #endif
            Spacer(minLength: Space.s)
            if let value {
                Text(value).textRole(.figureSecondary).foregroundStyle(ThemeColor.dim).lineLimit(1).fixedSize()
            }
            trailing.fixedSize()
            if chevron { RowChevron() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .modifier(DoneValue(isDone: isDone))
    }

    /// A short dim line above the title in tabular digits: an id ("MOR-412"), a date.
    public func overline(_ text: String?) -> Self {
        var row = self
        row.overline = text.map { Text(verbatim: $0) }
        return row
    }

    /// The overline as styled `Text`, to color one part of it: a due date in the danger color.
    /// `.overline(Text("MOR-412  ") + Text("Today").foregroundStyle(ThemeColor.danger))`
    public func overline(_ text: Text) -> Self {
        var row = self
        row.overline = text
        return row
    }

    /// Draws the title as done (dim, struck through), as `CheckRow` does: a closed issue, a finished task.
    public func done(_ isDone: Bool = true) -> Self {
        var row = self
        row.isDone = isDone
        return row
    }

    /// A key cap after the title on the Mac ("L" for Labels), for a row the app opens with that key. Drawn only; the
    /// app binds the key.
    public func keyHint(_ key: String?) -> Self {
        var row = self
        row.keyHint = key
        return row
    }

    /// How many lines the title may take before it truncates (2 by default); 1 for a dense one-line list.
    public func titleLineLimit(_ lines: Int) -> Self {
        var row = self
        row.titleLines = max(1, lines)
        return row
    }
}

public extension ListRow where Leading == EmptyView, Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil, value: String? = nil, chevron: Bool = false, isSelected: Bool = false) {
        self.init(title, subtitle: subtitle, value: value, chevron: chevron, isSelected: isSelected, leading: { EmptyView() }, trailing: { EmptyView() })
    }
}

public extension ListRow where Trailing == EmptyView {
    /// A row with something at its start: an `IconTile`, an avatar, a `CheckCircle`.
    init(_ title: String, subtitle: String? = nil, value: String? = nil, chevron: Bool = false, isSelected: Bool = false,
         @ViewBuilder leading: () -> Leading) {
        self.init(title, subtitle: subtitle, value: value, chevron: chevron, isSelected: isSelected, leading: leading, trailing: { EmptyView() })
    }
}

public extension ListRow where Leading == EmptyView {
    /// A row with a control or a mark at its end: a `Chip`, a pill button, a count.
    init(_ title: String, subtitle: String? = nil, value: String? = nil, chevron: Bool = false, isSelected: Bool = false,
         @ViewBuilder trailing: () -> Trailing) {
        self.init(title, subtitle: subtitle, value: value, chevron: chevron, isSelected: isSelected, leading: { EmptyView() }, trailing: trailing)
    }
}

/// A row with a switch at its end. The whole row is the switch's label, so VoiceOver reads it as one control.
/// `leading:` puts a mark before the title (a calendar's color as an `OptionMark`, an `IconTile`).
public struct ToggleRow: View {
    let title: String
    let subtitle: String?
    let leading: AnyView?
    @Binding var isOn: Bool

    public init(_ title: String, subtitle: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        leading = nil
        _isOn = isOn
    }

    public init(_ title: String, subtitle: String? = nil, isOn: Binding<Bool>, @ViewBuilder leading: () -> some View) {
        self.title = title
        self.subtitle = subtitle
        self.leading = AnyView(leading())
        _isOn = isOn
    }

    public var body: some View {
        RowFrame(isSelected: false) {
            Toggle(isOn: $isOn) {
                HStack(spacing: Space.m) {
                    if let leading { leading.accessibilityHidden(true) }
                    RowText(title: title, subtitle: subtitle)
                }
            }
            .toggleStyle(.themed)
        }
    }
}

/// A to-do row: a `CheckCircle` you tap, and a title that is struck through and dimmed once it's done. The optional
/// `value` sits at the end ("Today", "Done").
public struct CheckRow: View {
    let title: String
    let subtitle: String?
    let value: String?
    @Binding var isDone: Bool

    public init(_ title: String, subtitle: String? = nil, value: String? = nil, isDone: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        self.value = value
        _isDone = isDone
    }

    public var body: some View {
        Button { isDone.toggle() } label: {
            RowFrame(isSelected: false) {
                CheckCircle(isDone: isDone)
                RowText(title: title, subtitle: subtitle, isDone: isDone)
                Spacer(minLength: Space.s)
                if let value { Text(value).textRole(.secondary).foregroundStyle(ThemeColor.dim).lineLimit(1).fixedSize() }
            }
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.success, trigger: isDone) { _, done in done }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isDone ? "Done" : "Not done")
        .accessibilityAddTraits(.isButton)
    }
}

/// The round mark at the start of a to-do: a 22 pt ring in the dim color (3:1 on a card), filled with the done color
/// and a check once it's done. Draw it inside a button (`CheckRow` does); on its own it is a picture, not a control.
public struct CheckCircle: View {
    let isDone: Bool
    @ScaledMetric(relativeTo: .body) private var size = CheckCircle.size

    public init(isDone: Bool) { self.isDone = isDone }

    public var body: some View {
        ZStack {
            Circle().strokeBorder(ThemeColor.dim, lineWidth: CheckCircle.ringWidth).opacity(isDone ? 0 : 1)
            Circle().fill(ThemeColor.done).opacity(isDone ? 1 : 0)
            Image(systemName: "checkmark")
                .textRole(.caption, weight: .bold)
                .foregroundStyle(ThemeColor.onDone)
                .opacity(isDone ? 1 : 0)
        }
        .frame(width: size, height: size)
        .animation(Motion.press, value: isDone)
        .accessibilityHidden(true)
    }

    public static let size: CGFloat = 22
    public static let ringWidth: CGFloat = 1.5
}

public extension ThemeColor {
    /// A check or label on the done color: `onAccent` where it reads there at 3:1 (a glyph), else whichever of the
    /// text and background colors reads better.
    static let onDone = OnStatus(role: .done)
}

/// A glyph drawn on a status fill (`ThemeColor.onDone`, `Badge`'s count on the danger color): the theme's
/// `onAccent` when it reads on that fill, else the background or text color, whichever has more contrast.
public struct OnStatus: ShapeStyle, Sendable, Hashable {
    public let role: ColorRole

    public func resolve(in environment: EnvironmentValues) -> Color {
        let swatch = environment.sharedTheme.swatch(for: environment.colorScheme)
        return OnStatus.pick(on: swatch[role], swatch: swatch).color
    }

    static func pick(on fill: RGB, swatch: Swatch) -> RGB {
        if swatch.onAccent.contrast(with: fill) >= 4.5 { return swatch.onAccent }
        return [swatch.background, swatch.text, RGB(0x000000), RGB(0xFFFFFF)].max { $0.contrast(with: fill) < $1.contrast(with: fill) }!
    }
}

/// Rows of one group on one card, with a hairline between each (inset by the row padding, as iOS draws it).
/// The rows pad themselves; the card clips them to its corners.
public struct RowGroup<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id { RowSeparator() }
                    row
                }
            }
        }
        .cardSurface(.rows)
    }
}

/// The hairline between two rows, inset from the leading edge by the row padding.
public struct RowSeparator: View {
    public init() {}
    public var body: some View {
        Rectangle().fill(ThemeColor.line).frame(height: 1).padding(.leading, Space.l).accessibilityHidden(true)
    }
}

/// A card's title line with an optional action at its end ("See all") and a hairline under it. Put it first inside
/// a `Card`.
public struct CardHeader: View {
    let title: String
    let actionTitle: String?
    let action: (() -> Void)?

    public init(_ title: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: Space.m) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).textRole(.headline).foregroundStyle(ThemeColor.text).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s)
                if let actionTitle, let action {
                    // A 44 pt tap area that takes no more room in the line than the text.
                    Button(actionTitle, action: action)
                        .textRole(.footnote, weight: .semibold)
                        .foregroundStyle(ThemeColor.accent)
                        .buttonStyle(.plain)
                        .padding(Space.m)
                        .contentShape(Rectangle())
                        .padding(-Space.m)
                }
            }
            Rectangle().fill(ThemeColor.line).frame(height: 1).accessibilityHidden(true)
        }
    }
}

/// The frame every row shares: 44 pt tall at least, `Space.m` × `Space.l` padding, raised when selected. Use it
/// for a row whose content `ListRow` can't take (a styled title, a highlighted search passage, a spinner), so it
/// still lines up with the rows around it: `ListRowFrame { MyTitle(); Spacer(); Chip(…) }`.
public struct ListRowFrame<Content: View>: View {
    let isSelected: Bool
    let content: Content
    public init(isSelected: Bool = false, @ViewBuilder content: () -> Content) {
        self.isSelected = isSelected
        self.content = content()
    }

    public var body: some View { RowFrame(isSelected: isSelected) { content } }
}

/// Whether rows pad themselves (in a `RowGroup`) or leave it to the `List` or `Form` they sit in.
struct RowsInListKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var rowsInList: Bool {
        get { self[RowsInListKey.self] }
        set { self[RowsInListKey.self] = newValue }
    }
}

#if !os(watchOS)
public extension View {
    /// On a `Form` or `List` row whose first item isn't text (a `TextField`, then a `Dropdown`): its separator starts
    /// at the row's start, as the form's own rows' do. Without it the system starts the separator under the first
    /// text it finds, which can be a dropdown's value halfway across. Put it on the row's outer view.
    func separatorAtRowStart() -> some View {
        alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }
}
#endif

public extension View {
    /// Rows inside a system `List` or `Form`: they drop their own padding and take the list's insets, so a
    /// `ToggleRow` or `StepperRow` lines up with the form's own rows. Put it on the `Form`.
    func rowsInList() -> some View { environment(\.rowsInList, true) }
}

struct DoneValue: ViewModifier {
    let isDone: Bool
    func body(content: Content) -> some View {
        if let spoken = DoneValue.spoken(isDone) { content.accessibilityValue(spoken) } else { content }
    }

    /// "Done" for a done row; nothing otherwise, so a row's own value (a toggle's, a picker's) still reads.
    static func spoken(_ isDone: Bool) -> String? { isDone ? "Done" : nil }
}

/// The frame every row shares.
struct RowFrame<Content: View>: View {
    @Environment(\.rowsInList) private var inList
    let isSelected: Bool
    @ViewBuilder let content: Content
    var body: some View {
        HStack(spacing: Space.m) { content }
            .padding(.vertical, inList ? 0 : Space.m)
            .padding(.horizontal, inList ? 0 : Space.l)
            // In a list the list sets the row height (44 pt with its own insets), so the row adds none of its own.
            .frame(maxWidth: .infinity, minHeight: inList ? nil : Target.minimum, alignment: .leading)
            .background(isSelected ? AnyShapeStyle(ThemeColor.raised) : AnyShapeStyle(Color.clear))
            .contentShape(Rectangle())
    }
}

/// A row's title and the line under it.
struct RowText: View {
    let title: String
    let subtitle: String?
    var isDone = false
    var overline: Text?
    var titleLines = 2
    var titleRole: TextRole = .callout
    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            if let overline {
                overline.textRole(.figureSmall).foregroundStyle(ThemeColor.dim).lineLimit(1)
            }
            Text(title)
                .textRole(titleRole)
                .foregroundStyle(isDone ? ThemeColor.dim : ThemeColor.text)
                .strikethrough(isDone)
                .lineLimit(titleLines)
            if let subtitle {
                Text(subtitle).textRole(.footnote).foregroundStyle(ThemeColor.dim).lineLimit(2)
            }
        }
        .layoutPriority(1)
    }
}

struct RowChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .textRole(.footnote, weight: .semibold)
            .foregroundStyle(ThemeColor.faint)
            .accessibilityHidden(true)
    }
}

/// A switch drawn from the theme: a 48 × 28 capsule on the field color with a dim knob when off, the accent with an
/// `onAccent` knob when on. `.toggleStyle(.themed)`; `ToggleRow` uses it.
public struct ThemedToggleStyle: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ThemedToggle(configuration: configuration)
    }

    public static let width: CGFloat = 48
    public static let height: CGFloat = 28
    /// The knob's gap to the track's edge: a 22 pt knob in a 28 pt track.
    public static let knobInset: CGFloat = 3
}

private struct ThemedToggle: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.rowsInList) private var inList
    let configuration: ToggleStyleConfiguration

    var body: some View {
        let on = configuration.isOn
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: Space.m) {
                configuration.label
                Spacer(minLength: 0)
                Capsule(style: .circular)
                    .fill(on ? ThemeColor.accent : ThemeColor.field)
                    .overlay { Capsule(style: .circular).strokeBorder(on ? ThemeColor.accent : ThemeColor.line, lineWidth: 1) }
                    .overlay(alignment: on ? .trailing : .leading) {
                        Circle().fill(on ? ThemeColor.onAccent : ThemeColor.dim).padding(ThemedToggleStyle.knobInset)
                    }
                    .frame(width: ThemedToggleStyle.width, height: ThemedToggleStyle.height)
                    .opacity(isEnabled ? 1 : 0.5)
                    .animation(Motion.standard, value: on)
            }
            .frame(minHeight: inList ? nil : Target.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

public extension ToggleStyle where Self == ThemedToggleStyle {
    static var themed: ThemedToggleStyle { ThemedToggleStyle() }
}

#Preview("Rows") {
    @Previewable @State var on = true
    @Previewable @State var done = true
    @Previewable @State var open = false
    ScrollView {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionLabel("Today's items", count: 8)
            RowGroup {
                ListRow("Title only row")
                ListRow("Sourdough focaccia", subtitle: "Updated 2 hours ago · Baking")
                ListRow("Groceries budget", value: "$420.00")
                ListRow("Reading goals", value: "24 books", chevron: true, isSelected: true)
                ListRow("Row with IconTile", subtitle: "30 pt tinted square", chevron: true, leading: { IconTile(systemImage: "book", tone: .info) })
                ToggleRow("iCloud sync", isOn: $on)
                CheckRow("Renew library card", value: "Done", isDone: $done)
                CheckRow("Prep Sunday meal list", value: "Today", isDone: $open)
            }
            Card {
                VStack(alignment: .leading, spacing: Space.m) {
                    CardHeader("Monthly summary", actionTitle: "See all") {}
                    Text("A card with a header row.").textRole(.secondary).foregroundStyle(ThemeColor.dim)
                }
            }
        }
        .padding(Space.l)
    }
    .background(ThemeColor.background)
    .sharedTheme(.midnightSun)
}
