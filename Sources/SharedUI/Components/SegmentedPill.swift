import SwiftUI

/// Two to five choices in one capsule, the chosen one under a thumb that slides to it: a status ("Want / Reading /
/// Read"), a range ("Day / Week / Month"). Use it where a segmented `Picker` would go and the theme should draw it.
///
/// The track is the field color, 44 pt tall at least; the thumb is the accent's mark tint with a 1 pt accent
/// outline, and its label is the text color in semibold (an accent label on the tint misses 4.5:1 in some themes).
/// The thumb slides on `Motion.standard`; under Reduce Motion it moves without sliding. At accessibility text sizes
/// the labels wrap and the pill grows taller. VoiceOver reads the group by its title and each choice as a button,
/// the chosen one selected.
///
/// ```swift
/// SegmentedPill("Status", selection: $status, options: Status.allCases) { $0.label }
/// SegmentedPill("Layout", selection: $layout, options: [.list, .grid]) { $0.name }.segmentImage(iconOnly: true) { $0.symbol }
/// ```
/// The track takes the theme's control shape (`ControlLook.shape`). Six or more options scroll sideways, each segment
/// as wide as its label. `.controlSize(.small)` is the toolbar size: the look's control height, no 44 pt minimum, and
/// segments as wide as their labels rather than the toolbar's width. In a toolbar put it in a `ControlToolbarItem`,
/// so the iOS 26 glass platter doesn't wash out its track.
public struct SegmentedPill<Value: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlLook) private var look
    @Environment(\.controlSize) private var controlSize
    @Namespace private var thumbSpace
    let title: String
    @Binding var selection: Value
    let options: [Value]
    let label: (Value) -> String
    private var image: ((Value) -> String)?
    private var iconOnly = false

    /// `label` names each option. Two to twelve options (`SegmentedPill.optionCount`) draw the pill; with fewer or
    /// more (a list known only at run time) it draws a `Dropdown` of the same options instead (on watchOS, which has
    /// no dropdown, it still asserts).
    public init(_ title: String, selection: Binding<Value>, options: [Value], label: @escaping (Value) -> String) {
        #if os(watchOS)
        assert(Self.optionCount.contains(options.count), "SegmentedPill takes \(Self.optionCount) options, not \(options.count)")
        #endif
        self.title = title
        _selection = selection
        self.options = options
        self.label = label
    }

    /// A symbol in each segment. `iconOnly` draws the symbol alone; the label is still what VoiceOver reads.
    public func segmentImage(iconOnly: Bool = false, _ image: @escaping (Value) -> String) -> Self {
        var copy = self
        copy.image = image
        copy.iconOnly = iconOnly
        return copy
    }

    /// Up to this many options share the track equally; more scroll.
    public static var equalCount: Int { 5 }

    private var isToolbar: Bool { ButtonMetrics.isSmall(controlSize) }
    /// `.small` or `.mini` on any platform: the pill sits in a toolbar and keeps its own width. (The 44 pt height
    /// stays on iPhone, where a toolbar item is that tall anyway.)
    private var keepsOwnWidth: Bool { controlSize == .small || controlSize == .mini }
    private var segmentHeight: CGFloat {
        (isToolbar ? look.height : Target.minimum) - 2 * SegmentedPillMetrics.inset
    }

    private var trackShape: ControlShape { ControlShape(look.shape) }

    /// Fewer or more options than the pill draws: they go in a dropdown.
    var fallsBackToDropdown: Bool { !Self.optionCount.contains(options.count) }

    public var body: some View {
        #if !os(watchOS)
        if fallsBackToDropdown {
            fallback
        } else {
            pill
        }
        #else
        pill
        #endif
    }

    #if !os(watchOS)
    var fallback: Dropdown<Value> {
        let dropdown = Dropdown(title, selection: $selection, options: options, label: label)
        guard let image else { return dropdown }
        return dropdown.optionImage { image($0) }
    }
    #endif

    private var pill: some View {
        Group {
            if options.count > Self.equalCount { scrolling } else { equal }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var thumb: some View {
        trackShape
            .fill(ThemeColor.accent.soft(.mark))
            .overlay { trackShape.strokeBorder(isEnabled ? ThemeColor.accent : ThemeColor.faint, lineWidth: 1) }
    }

    /// Six or more options: segments as wide as their labels in a row that scrolls, the thumb moving between them.
    private var scrolling: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(Array(options.enumerated()), id: \.offset) { offset, option in
                        segment(option, selected: option == selection)
                            .padding(.horizontal, Space.xs)
                            .frame(minWidth: segmentHeight * 1.6)
                            .fixedSize()
                            .background {
                                if option == selection { thumb.matchedGeometryEffect(id: "thumb", in: thumbSpace) }
                            }
                            .id(offset)
                    }
                }
                .padding(SegmentedPillMetrics.inset)
                .animation(reduceMotion ? nil : Motion.standard, value: selection)
            }
            .scrollIndicators(.hidden)
            .background(ThemeColor.field, in: trackShape)
            .clipShape(trackShape)
            .onChange(of: selection) {
                guard let index = options.firstIndex(of: selection) else { return }
                withAnimation(Motion.resolved(Motion.standard, reduceMotion: reduceMotion)) { proxy.scrollTo(index, anchor: .center) }
            }
        }
    }

    private var equal: some View {
        let index = options.firstIndex(of: selection)
        // Equal segments, so the thumb (one segment wide) sits exactly under the chosen label even when a long
        // label wraps at the accessibility sizes.
        return EqualSegments {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                segment(option, selected: option == selection)
            }
        }
        .padding(SegmentedPillMetrics.inset)
        .background {
            GeometryReader { geo in
                if let index {
                    let width = SegmentedPillMetrics.thumbWidth(count: options.count, width: geo.size.width)
                    thumb
                        .frame(width: width, height: max(0, geo.size.height - 2 * SegmentedPillMetrics.inset))
                        .offset(x: SegmentedPillMetrics.thumbOffset(index: index, count: options.count, width: geo.size.width),
                                y: SegmentedPillMetrics.inset)
                        .animation(reduceMotion ? nil : Motion.standard, value: index)
                }
            }
        }
        .background(ThemeColor.field, in: trackShape)
        // In a toolbar the segments are as wide as their labels, not the width the toolbar offers.
        .fixedSize(horizontal: keepsOwnWidth, vertical: false)
    }

    private func segment(_ option: Value, selected: Bool) -> some View {
        Button {
            selection = option
        } label: {
            HStack(spacing: Space.xs) {
                if let image { Image(systemName: image(option)) }
                if !iconOnly { Text(label(option)) }
            }
                .textRole(isToolbar ? .footnote : .secondary, weight: selected ? .semibold : .regular)
                .foregroundStyle(!isEnabled ? ThemeColor.faint : selected ? ThemeColor.text : ThemeColor.dim)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, Space.s)
                .padding(.vertical, Space.xs)
                .frame(maxWidth: .infinity, minHeight: segmentHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(option))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// How many options a pill takes.
    public static var optionCount: ClosedRange<Int> { 2...12 }
}

/// Lays its children side by side at one width each, the track's width shared equally, all as tall as the tallest.
/// An `HStack` would give a long label more room, and the thumb would no longer cover its segment.
struct EqualSegments: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let count = CGFloat(subviews.count)
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max()! * count
        let each = ProposedViewSize(width: width / count, height: nil)
        return CGSize(width: width, height: subviews.map { $0.sizeThatFits(each).height }.max()!)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let each = bounds.width / CGFloat(max(subviews.count, 1))
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + CGFloat(index) * each, y: bounds.minY),
                          proposal: ProposedViewSize(width: each, height: bounds.height))
        }
    }
}

/// The thumb's geometry, apart from the view so it can be tested.
public enum SegmentedPillMetrics {
    /// The gap between the track's edge and the thumb.
    public static let inset: CGFloat = Space.xxs

    /// One segment's width inside a track `width` wide.
    public static func thumbWidth(count: Int, width: CGFloat) -> CGFloat {
        guard count > 0 else { return 0 }
        return max(0, (width - 2 * inset) / CGFloat(count))
    }

    /// The thumb's leading edge for the option at `index`.
    public static func thumbOffset(index: Int, count: Int, width: CGFloat) -> CGFloat {
        inset + CGFloat(min(max(index, 0), max(count - 1, 0))) * thumbWidth(count: count, width: width)
    }
}

private struct SegmentedPillPreview: View {
    @State private var status = "Reading"
    @State private var range = "Week"

    var body: some View {
        VStack(spacing: Space.l) {
            SegmentedPill("Status", selection: $status, options: ["Want", "Reading", "Read", "Gave up"]) { $0 }
            SegmentedPill("Range", selection: $range, options: ["Day", "Week"]) { $0 }
            SegmentedPill("Range", selection: $range, options: ["Day", "Week", "Month"]) { $0 }.disabled(true)
        }
        .padding(Space.l)
    }
}

#Preview("SegmentedPill") {
    HStack(spacing: 0) {
        SegmentedPillPreview().sharedTheme(.stacks).environment(\.colorScheme, .dark)
        SegmentedPillPreview().sharedTheme(.stacks).environment(\.colorScheme, .light)
    }
}
