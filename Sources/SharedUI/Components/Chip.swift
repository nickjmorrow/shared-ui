import SwiftUI

/// A short status or tag on a capsule: "Today", "3 left", a label name. Not a button; wrap it in
/// `Button { } label: { Chip(...) }.buttonStyle(.pressable)` when tapping it does something.
public struct Chip: View {
    public enum Tone: Sendable, CaseIterable {
        case neutral, accent, done, danger, warning, info, record

        /// The role the chip's text (soft) or fill (filled) takes.
        public var role: ColorRole {
            switch self {
            case .neutral: .dim
            case .accent: .accent
            case .done: .done
            case .danger: .danger
            case .warning: .warning
            case .info: .info
            case .record: .record
            }
        }
    }

    let text: String
    let systemImage: String?
    let tone: Tone
    let filled: Bool

    /// `filled: false` (the default) is a soft tint behind colored text; `filled: true` is a solid fill, for the one
    /// chip on a row that must stand out.
    public init(_ text: String, systemImage: String? = nil, tone: Tone = .neutral, filled: Bool = false) {
        self.text = text
        self.systemImage = systemImage
        self.tone = tone
        self.filled = filled
    }

    public var body: some View {
        let color = ThemeColor(tone.role)
        HStack(spacing: Space.xs) {
            if let systemImage { Image(systemName: systemImage).imageScale(.small) }
            Text(text).lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .monospacedDigit()
        .foregroundStyle(filled ? AnyShapeStyle(ThemeColor.onAccent) : AnyShapeStyle(color))
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xxs)
        .background(filled ? AnyShapeStyle(color) : AnyShapeStyle(color.opacity(0.16)), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Chips") {
    VStack(alignment: .leading, spacing: Space.s) {
        HStack { ForEach(Chip.Tone.allCases, id: \.self) { Chip(String(describing: $0).capitalized, tone: $0) } }
        HStack {
            Chip("Today", systemImage: "sun.max.fill", tone: .accent, filled: true)
            Chip("PR", systemImage: "trophy.fill", tone: .record)
        }
    }
    .padding(Space.l)
    .sharedTheme(.coinbox)
}
