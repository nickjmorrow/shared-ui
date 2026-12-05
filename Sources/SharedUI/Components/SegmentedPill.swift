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
/// ```
public struct SegmentedPill<Value: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    @Binding var selection: Value
    let options: [Value]
    let label: (Value) -> String

    /// `options` must hold two to five values (`SegmentedPill.optionCount`); `label` names each one.
    public init(_ title: String, selection: Binding<Value>, options: [Value], label: @escaping (Value) -> String) {
        assert(Self.optionCount.contains(options.count), "SegmentedPill takes \(Self.optionCount) options, not \(options.count)")
        self.title = title
        _selection = selection
        self.options = options
        self.label = label
    }

    public var body: some View {
        let index = options.firstIndex(of: selection)
        // Equal segments, so the thumb (one segment wide) sits exactly under the chosen label even when a long
        // label wraps at the accessibility sizes.
        EqualSegments {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                segment(option, selected: option == selection)
            }
        }
        .padding(SegmentedPillMetrics.inset)
        .background {
            GeometryReader { geo in
                if let index {
                    let width = SegmentedPillMetrics.thumbWidth(count: options.count, width: geo.size.width)
                    Capsule(style: .continuous)
                        .fill(ThemeColor.accent.soft(.mark))
                        .overlay { Capsule(style: .continuous).strokeBorder(isEnabled ? ThemeColor.accent : ThemeColor.faint, lineWidth: 1) }
                        .frame(width: width, height: max(0, geo.size.height - 2 * SegmentedPillMetrics.inset))
                        .offset(x: SegmentedPillMetrics.thumbOffset(index: index, count: options.count, width: geo.size.width),
                                y: SegmentedPillMetrics.inset)
                        .animation(reduceMotion ? nil : Motion.standard, value: index)
                }
            }
        }
        .background(ThemeColor.field, in: Capsule(style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func segment(_ option: Value, selected: Bool) -> some View {
        Button {
            selection = option
        } label: {
            Text(label(option))
                .textRole(.secondary, weight: selected ? .semibold : .regular)
                .foregroundStyle(!isEnabled ? ThemeColor.faint : selected ? ThemeColor.text : ThemeColor.dim)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, Space.s)
                .padding(.vertical, Space.xs)
                .frame(maxWidth: .infinity, minHeight: Target.minimum - 2 * SegmentedPillMetrics.inset)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// How many options a pill takes.
    public static var optionCount: ClosedRange<Int> { 2...5 }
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
