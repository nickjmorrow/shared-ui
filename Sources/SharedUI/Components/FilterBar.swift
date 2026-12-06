import SwiftUI

#if !os(watchOS)
// watchOS has no Menu or popover.

/// What a filter bar's style is given: its parts, already built.
public struct FilterBarStyleConfiguration {
    /// The chips, in a row that scrolls sideways.
    public let chips: AnyView
    /// The control pinned at the trailing edge (a `SortMenu`), or nil.
    public let trailing: AnyView?
    /// "12 shown", or nil.
    public let count: String?
    /// Clears every filter; nil while none is in use.
    public let clear: (() -> Void)?
    public let look: ControlLook
    /// The inset at each end: the screen gutter (`Space.l`) by default, 0 under `.filterBarGutter(0)` for a screen
    /// that already pads its content.
    public let gutter: CGFloat
}

/// How a filter bar lays out its parts. Set one with `.filterBarStyle(_:)`.
@MainActor @preconcurrency
public protocol FilterBarStyle {
    associatedtype Body: View
    typealias Configuration = FilterBarStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

/// The default: the chips scroll under a hairline-divided pinned trailing control; the count and Clear sit on a line
/// under them, so nothing appearing pushes the chips about.
public struct ThemedFilterBarStyle: FilterBarStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s) {
                ScrollView(.horizontal) {
                    HStack(spacing: Space.s) { configuration.chips }
                        .padding(.horizontal, configuration.gutter)
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
                .mask(FilterBarFade(fadesTrailing: configuration.trailing != nil))
                if let trailing = configuration.trailing {
                    Rectangle().fill(ThemeColor.line).frame(width: 1, height: configuration.look.height - Space.s)
                    trailing.padding(.trailing, configuration.gutter)
                }
            }
            FilterBarFooter(configuration: configuration)
        }
        .animate(Motion.standard, value: configuration.clear == nil)
    }
}

/// The line under the chips: the count at the start, Clear at the end, while either is there.
struct FilterBarFooter: View {
    let configuration: FilterBarStyleConfiguration
    var body: some View {
            if configuration.count != nil || configuration.clear != nil {
                HStack {
                    if let count = configuration.count {
                        Text(count).textRole(.footnote).monospacedDigit().foregroundStyle(ThemeColor.dim)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: Space.s)
                    if let clear = configuration.clear {
                        Button("Clear", action: clear)
                            .buttonStyle(.pressable)
                            .textRole(.footnote, weight: .semibold)
                            .foregroundStyle(ThemeColor.accent)
                            .frame(minWidth: Target.minimum, minHeight: FilterChip.hitHeight(.regular))
                            .contentShape(Rectangle())
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, configuration.gutter)
                #if !os(macOS)
                // The chips' 44 pt targets already leave 6 pt under the drawn chip.
                .padding(.top, -Space.xs)
                #endif
            }
    }
}

/// Everything on one line: the chips and Clear scroll; the count and the trailing control stay pinned at the end.
/// For a toolbar or a wide Mac pane where a second line costs too much.
public struct InlineFilterBarStyle: FilterBarStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s) {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s) {
                    configuration.chips
                    if let clear = configuration.clear {
                        Button("Clear", action: clear)
                            .buttonStyle(.pressable)
                            .textRole(.footnote, weight: .semibold)
                            .foregroundStyle(ThemeColor.accent)
                            .frame(minWidth: Target.minimum, minHeight: FilterChip.hitHeight(.regular))
                            .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, configuration.gutter)
            }
            .scrollIndicators(.hidden)
            .mask(FilterBarFade(fadesTrailing: configuration.trailing != nil || configuration.count != nil))
            if configuration.trailing != nil || configuration.count != nil {
                Rectangle().fill(ThemeColor.line).frame(width: 1, height: configuration.look.height - Space.s)
                if let count = configuration.count {
                    Text(count).textRole(.footnote).monospacedDigit().foregroundStyle(ThemeColor.dim).lineLimit(1)
                        .fixedSize()
                }
                configuration.trailing
            }
        }
        .padding(.trailing, configuration.trailing != nil || configuration.count != nil ? configuration.gutter : 0)
    }
}

/// Every chip in view, wrapping onto more lines instead of one row that scrolls: for a short, fixed set of filters
/// (a handful of topics) that should all show at once. The trailing control ends the last line; the count and Clear
/// sit on a line under the chips, as in the themed style.
public struct WrappingFilterBarStyle: FilterBarStyle {
    public init() {}

    // An iPhone chip's 44 pt target around a smaller drawn chip already leaves a gap between lines.
    #if os(iOS)
    static let lineSpacing: CGFloat = 0
    #else
    static let lineSpacing: CGFloat = Space.s
    #endif

    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowLayout(spacing: Self.lineSpacing) {
                configuration.chips
                configuration.trailing
            }
            .padding(.horizontal, configuration.gutter)
            FilterBarFooter(configuration: configuration)
        }
        .animate(Motion.standard, value: configuration.clear == nil)
    }
}

public extension FilterBarStyle where Self == ThemedFilterBarStyle {
    static var themed: ThemedFilterBarStyle { ThemedFilterBarStyle() }
}

public extension FilterBarStyle where Self == InlineFilterBarStyle {
    static var inline: InlineFilterBarStyle { InlineFilterBarStyle() }
}

public extension FilterBarStyle where Self == WrappingFilterBarStyle {
    static var wrapping: WrappingFilterBarStyle { WrappingFilterBarStyle() }
}

/// Fades the scrolling chips out at the edge they run under, so a chip cut off reads as "more this way".
struct FilterBarFade: View {
    let fadesTrailing: Bool
    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
            if fadesTrailing {
                LinearGradient(stops: [.init(color: Color.primary, location: 0), .init(color: .clear, location: 1)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: Space.l)
            }
        }
    }
}

/// A row of filters: `MenuChip`s and `FilterChip`s that scroll sideways, a control pinned at the end that never
/// scrolls away (a `SortMenu`), and under them the result count and a Clear that appears while any filter is on.
///
/// ```swift
/// FilterBar(count: "\(books.count) shown", clear: filters.isEmpty ? nil : { filters = .init() }) {
///     MenuChip("Genre", selection: $filters.genres, options: Genre.allCases) { $0.name }
///     MenuChip("Status", selection: $filters.status, options: Status.allCases) { $0.name }
/// } trailing: {
///     SortMenu(selection: $sort, options: BookSort.allCases, ascending: $ascending) { $0.name }
/// }
/// ```
/// It pads itself to the screen gutters (`Space.l`): put it edge to edge, or set `.filterBarGutter(0)` on a screen that
/// already pads its content. `.filterBarStyle(.wrapping)` shows every chip at once on as many lines as they need.
public struct FilterBar<Chips: View, Trailing: View>: View {
    @Environment(\.filterBarStyle) private var style
    @Environment(\.controlLook) private var look
    @Environment(\.filterBarGutter) private var gutter
    let count: String?
    let clear: (() -> Void)?
    let chips: Chips
    let trailing: Trailing?

    public init(count: String? = nil, clear: (() -> Void)? = nil, @ViewBuilder chips: () -> Chips,
                @ViewBuilder trailing: () -> Trailing) {
        self.count = count
        self.clear = clear
        self.chips = chips()
        self.trailing = trailing()
    }

    var configuration: FilterBarStyleConfiguration {
        FilterBarStyleConfiguration(chips: AnyView(chips), trailing: trailing.map { AnyView($0) }, count: count,
                                    clear: clear, look: look, gutter: gutter)
    }

    public var body: some View {
        Group {
            if let style { style.makeBody(configuration) } else { ThemedFilterBarStyle().makeBody(configuration: configuration) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Filters")
    }
}

public extension FilterBar where Trailing == EmptyView {
    init(count: String? = nil, clear: (() -> Void)? = nil, @ViewBuilder chips: () -> Chips) {
        self.count = count
        self.clear = clear
        self.chips = chips()
        trailing = nil
    }
}

struct AnyFilterBarStyle: @unchecked Sendable {
    private let make: @MainActor (FilterBarStyleConfiguration) -> AnyView
    @MainActor init<Style: FilterBarStyle>(_ style: Style) { make = { AnyView(style.makeBody(configuration: $0)) } }
    @MainActor func makeBody(_ configuration: FilterBarStyleConfiguration) -> AnyView { make(configuration) }
}

extension EnvironmentValues {
    @Entry var filterBarStyle: AnyFilterBarStyle?
    @Entry var filterBarGutter: CGFloat = Space.l
}

public extension View {
    /// Lays out every `FilterBar` below with `style`.
    func filterBarStyle<Style: FilterBarStyle>(_ style: Style) -> some View {
        environment(\.filterBarStyle, AnyFilterBarStyle(style))
    }

    /// The inset at each end of every `FilterBar` below: `Space.l` (the screen gutter) unless set. `0` for a bar on a
    /// screen or card that already pads its content.
    func filterBarGutter(_ gutter: CGFloat) -> some View {
        environment(\.filterBarGutter, gutter)
    }
}

/// A sort control: the field and its direction ("Recently added ↓") on a chip that opens a menu of fields, then
/// Ascending and Descending. Drawn by the `MenuChip` style in force, lit while the sort isn't `resting`.
public struct SortMenu<Field: Hashable>: View {
    @Binding var selection: Field
    @Binding var ascending: Bool
    let options: [Field]
    let resting: Field?
    let label: (Field) -> String
    let ascendingLabel: String
    let descendingLabel: String

    /// `resting` is the app's default sort: the chip lights up when the sort is anything else.
    public init(selection: Binding<Field>, options: [Field], ascending: Binding<Bool>, resting: Field? = nil,
                ascendingLabel: String = "Ascending", descendingLabel: String = "Descending",
                label: @escaping (Field) -> String) {
        _selection = selection
        _ascending = ascending
        self.options = options
        self.resting = resting
        self.label = label
        self.ascendingLabel = ascendingLabel
        self.descendingLabel = descendingLabel
    }

    static func arrow(ascending: Bool) -> String { ascending ? "arrow.up" : "arrow.down" }

    public var body: some View {
        MenuChip(label(selection), systemImage: nil, isActive: resting.map { $0 != selection } ?? false,
                 trailingImage: Self.arrow(ascending: ascending)) {
            Section {
                ForEach(options, id: \.self) { option in
                    Button { selection = option } label: {
                        if option == selection { Label(label(option), systemImage: "checkmark") } else { Text(label(option)) }
                    }
                }
            }
            Section {
                Button { ascending = true } label: {
                    if ascending { Label(ascendingLabel, systemImage: "checkmark") } else { Text(ascendingLabel) }
                }
                Button { ascending = false } label: {
                    if !ascending { Label(descendingLabel, systemImage: "checkmark") } else { Text(descendingLabel) }
                }
            }
        }
        .accessibilityLabel("Sort")
        .accessibilityValue("\(label(selection)), \(ascending ? ascendingLabel : descendingLabel)")
    }
}
#endif
