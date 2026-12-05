import SwiftUI

/// A thin read-so-far line: a capsule track in the line color with an accent fill for `fraction` (0...1). 2 pt by
/// default, 2 to 4 pt (`ProgressLine.thicknessRange`). Any progress above zero shows at least a dot as long as the
/// line is thick. Decoration unless given a `label`, since the text beside it usually says the same ("42% read").
public struct ProgressLine: View {
    let fraction: Double
    let thickness: CGFloat
    let label: String?
    let tone: Chip.Tone

    /// `tone` colors the fill by status where the line says how something stands (Coinbox's categories: done when
    /// funded, warning when short, danger when overspent); the accent otherwise. `.neutral` fills with dim.
    public init(_ fraction: Double, tone: Chip.Tone = .accent, thickness: CGFloat = Space.xxs, label: String? = nil) {
        self.fraction = fraction
        self.tone = tone
        self.thickness = min(max(thickness, Self.thicknessRange.lowerBound), Self.thicknessRange.upperBound)
        self.label = label
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(ThemeColor.line)
                Capsule().fill(ThemeColor(tone.role)).frame(width: Self.fillWidth(fraction: fraction, width: geo.size.width, thickness: thickness))
            }
        }
        .frame(height: thickness)
        .accessibilityElement()
        .accessibilityHidden(label == nil)
        .accessibilityLabel(label ?? "")
        .accessibilityValue(ProgressText.percent(fraction))
    }

    /// The thicknesses the line may be drawn at.
    public static let thicknessRange: ClosedRange<CGFloat> = Space.xxs...Space.xs

    /// The fill's width: none at zero, at least `thickness` (a dot) above it, never past the track.
    public static func fillWidth(fraction: Double, width: CGFloat, thickness: CGFloat) -> CGFloat {
        let f = ProgressText.clamped(fraction)
        guard f > 0, width > 0 else { return 0 }
        return min(width, max(thickness, width * f))
    }
}

/// A progress bar you drag (or click) to move: a track in the line color, an accent fill and a round thumb that
/// grows while dragged. While dragging, `preview` draws above the thumb ("Page 218 · Chapter 12"), kept inside the
/// bar's width; letting go calls `onCommit` with the fraction. `dragging`, if given, follows the finger (0...1, nil
/// when not dragging), for a screen that shows the destination elsewhere too.
///
/// It is `Target.minimum` tall. VoiceOver reads `accessibilityLabel` with `valueText` and swipes up or down by
/// `step`, committing each step. Disabled, the fill and thumb are faint and dragging does nothing.
public struct Scrubber<Preview: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @State private var drag: Double?
    @State private var previewSize: CGSize = .zero
    let value: Double
    let accessibilityLabel: String
    let valueText: (Double) -> String
    let step: Double
    let dragging: Binding<Double?>?
    let onCommit: (Double) -> Void
    let preview: (Double) -> Preview

    public init(value: Double, accessibilityLabel: String, step: Double = 0.1, dragging: Binding<Double?>? = nil,
                valueText: @escaping (Double) -> String = ProgressText.percent,
                onCommit: @escaping (Double) -> Void, @ViewBuilder preview: @escaping (Double) -> Preview) {
        self.value = value
        self.accessibilityLabel = accessibilityLabel
        self.valueText = valueText
        self.step = step
        self.dragging = dragging
        self.onCommit = onCommit
        self.preview = preview
    }

    private var shown: Double { ProgressText.clamped(drag ?? value) }

    public var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let thumb = drag == nil ? Self.thumbSize : Self.draggingThumbSize
            let ink = isEnabled ? ThemeColor.accent : ThemeColor.faint
            ZStack(alignment: .leading) {
                Capsule().fill(ThemeColor.line).frame(height: Self.trackHeight)
                Capsule().fill(ink).frame(width: width * shown, height: Self.trackHeight)
                Circle()
                    .fill(ink)
                    .frame(width: thumb, height: thumb)
                    .offset(x: width * shown - thumb / 2)
                    .animate(Motion.press, value: drag == nil)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        guard isEnabled else { return }
                        setDrag(Self.fraction(x: g.location.x, width: width))
                    }
                    .onEnded { g in
                        guard isEnabled else { return }
                        setDrag(nil)
                        onCommit(Self.fraction(x: g.location.x, width: width))
                    }
            )
            .overlay(alignment: .topLeading) {
                if let drag {
                    preview(drag)
                        .fixedSize()
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { previewSize = $0 }
                        .offset(x: Self.previewX(fraction: drag, width: width, previewWidth: previewSize.width),
                                y: -(previewSize.height + Space.s))
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(height: Target.minimum)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(valueText(value))
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            onCommit(Self.stepped(value, by: direction == .increment ? step : -step))
        }
    }

    private func setDrag(_ value: Double?) {
        drag = value
        dragging?.wrappedValue = value
    }

    /// The track's height.
    public static var trackHeight: CGFloat { Space.xs }
    /// The thumb's diameter at rest and while dragged.
    public static var thumbSize: CGFloat { Space.m }
    public static var draggingThumbSize: CGFloat { Space.l + Space.xs }

    /// The fraction under a point `x` along a bar `width` wide, 0...1.
    public static func fraction(x: CGFloat, width: CGFloat) -> Double {
        guard width > 0 else { return 0 }
        return ProgressText.clamped(Double(x / width))
    }

    /// `value` moved by `step`, kept in 0...1.
    public static func stepped(_ value: Double, by step: Double) -> Double { ProgressText.clamped(value + step) }

    /// The preview's leading edge: centered over the thumb, but never past either end of the bar. A preview wider
    /// than the bar starts at its leading edge.
    public static func previewX(fraction: Double, width: CGFloat, previewWidth: CGFloat) -> CGFloat {
        min(max(0, width * ProgressText.clamped(fraction) - previewWidth / 2), max(0, width - previewWidth))
    }
}

public extension Scrubber where Preview == EmptyView {
    /// A scrubber with no preview while dragging.
    init(value: Double, accessibilityLabel: String, step: Double = 0.1, dragging: Binding<Double?>? = nil,
         valueText: @escaping (Double) -> String = ProgressText.percent, onCommit: @escaping (Double) -> Void) {
        self.init(value: value, accessibilityLabel: accessibilityLabel, step: step, dragging: dragging, valueText: valueText,
                  onCommit: onCommit) { _ in EmptyView() }
    }
}

/// The standard floating label for a `Scrubber`'s preview: a title over a figure on the raised color, with the
/// shadow. `Scrubber(…) { f in ScrubberPreview(title: chapter(f), detail: "Page \(page(f))") }`.
public struct ScrubberPreview: View {
    let title: String?
    let detail: String

    public init(title: String? = nil, detail: String) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        VStack(spacing: Space.xxs) {
            if let title, !title.isEmpty {
                Text(title).textRole(.callout, weight: .semibold).foregroundStyle(ThemeColor.text).lineLimit(1)
            }
            Text(detail).textRole(.figureSmall).foregroundStyle(ThemeColor.text)
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.s)
        .frame(maxWidth: ScrubberPreview.maxWidth)
        .background(ThemeColor.raised, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .shadow(color: ThemeOverlay.shadowColor, radius: Space.s, y: Space.xxs)
    }

    /// The widest the label grows before its title truncates.
    public static let maxWidth: CGFloat = 240
}

/// Progress as text, for VoiceOver and labels.
public enum ProgressText {
    /// "42%" for 0.42; values outside 0...1 are clamped.
    public static func percent(_ fraction: Double) -> String { "\(Int((clamped(fraction) * 100).rounded()))%" }

    /// `fraction` kept in 0...1 (NaN is 0).
    public static func clamped(_ fraction: Double) -> Double { fraction.isNaN ? 0 : min(1, max(0, fraction)) }
}

private struct ProgressPreview: View {
    @State private var value = 0.42

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Scrubber(value: value, accessibilityLabel: "Position", step: 0.05, onCommit: { value = $0 }) { f in
                ScrubberPreview(title: "Chapter 12", detail: "Page \(Int(f * 288)) of 288")
            }
            .padding(.top, Space.xxl + Space.l)
            Scrubber(value: 0.3, accessibilityLabel: "Position", onCommit: { _ in }).disabled(true)
            ProgressLine(value)
            ProgressLine(0.01, thickness: 3)
            ProgressLine(0.8, thickness: Space.xs, label: "Read")
        }
        .padding(Space.l)
    }
}

#Preview("Scrubber and ProgressLine") {
    HStack(spacing: 0) {
        ProgressPreview().sharedTheme(.stacks).environment(\.colorScheme, .dark)
        ProgressPreview().sharedTheme(.stacks).environment(\.colorScheme, .light)
    }
}
