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

    public enum Size: Sendable, CaseIterable {
        /// Caption text: a tag or status in a row.
        case regular
        /// Body text with more padding: an amount or state that is the row's main fact.
        case large

        var style: Font.TextStyle { self == .regular ? .caption : .body }
        /// Roomier since 0.6.1, as both overhaul sheets drew them: `Space.m` at the sides, `Space.xs` above and below.
        var horizontal: CGFloat { Space.m }
        var vertical: CGFloat { Space.xs }
    }

    private enum Paint { case tone(Tone), custom(Color) }
    private enum Look { case standard, outlined, quiet }

    @Environment(\.self) private var environment
    let text: String
    let systemImage: String?
    private var trailingSystemImage: String?
    private let paint: Paint
    let filled: Bool
    let size: Size
    private var iconOnly = false
    private var look = Look.standard
    private var multicolor = false

    /// `filled: false` (the default) is a soft tint behind colored text; `filled: true` is a solid fill, for the one
    /// chip on a row that must stand out. `trailingSystemImage` is a symbol after the text: "chevron.down" on a chip
    /// that is a `Menu`'s label.
    public init(_ text: String, systemImage: String? = nil, trailingSystemImage: String? = nil, tone: Tone = .neutral,
                filled: Bool = false, size: Size = .regular) {
        self.text = text
        self.systemImage = systemImage
        self.trailingSystemImage = trailingSystemImage
        paint = .tone(tone)
        self.filled = filled
        self.size = size
    }

    /// A chip in a color that is data, not the theme's: a label's or calendar's stored color
    /// (`RGB(hex: label.color)?.color`). Filled, its text is black or white, whichever reads on the color.
    public init(_ text: String, systemImage: String? = nil, color: Color, filled: Bool = false, size: Size = .regular) {
        self.text = text
        self.systemImage = systemImage
        paint = .custom(color)
        self.filled = filled
        self.size = size
    }

    /// A chip that is only a symbol: a state mark in a dense row. `label` is what VoiceOver reads.
    public init(systemImage: String, label: String, tone: Tone = .neutral, filled: Bool = false, size: Size = .regular) {
        text = label
        self.systemImage = systemImage
        paint = .tone(tone)
        self.filled = filled
        self.size = size
        iconOnly = true
    }

    /// The chip as a thin outline on the card color with regular-weight text: a `Menu`'s label in a filter bar, or a
    /// tag that should sit quietly. A neutral chip's text is the text color; other tones keep their color.
    public func outlined() -> Chip {
        var chip = self
        chip.look = .outlined
        return chip
    }

    /// The chip as dim text on the field color: an amount or state that is empty ("$0.00", "None"), beside filled
    /// chips for the ones that aren't.
    /// Draws the chip's symbols in their own colors (a weather symbol's sun and cloud) instead of the chip's ink.
    /// The text keeps the tone, so the chip still reads without the color. Only a symbol with a multicolor variant
    /// changes: for weather use the `.fill` names (`cloud.sun.fill`, `cloud.rain.fill`), since the outline ones
    /// have none and stay the chip's ink. A symbol's white parts (a cloud) are faint on a light theme's chip fill;
    /// the temperature beside it carries the meaning, so don't rely on the symbol alone.
    public func multicolorSymbol() -> Chip {
        var chip = self
        chip.multicolor = true
        return chip
    }

    public func quiet() -> Chip {
        var chip = self
        chip.look = .quiet
        return chip
    }

    /// Whether a chip's text is a number ("$147.40", "-12", "3:05"): it has a digit and no letters. A large chip
    /// sets such text in the theme's figure design.
    public static func isFigure(_ text: String) -> Bool {
        text.contains(where: \.isNumber) && !text.contains(where: \.isLetter)
    }

    /// Black or white, whichever has more contrast on a fill of this WCAG luminance (0 to 1).
    public static func ink(onLuminance luminance: Double) -> RGB {
        luminance > 0.179 ? RGB(0x000000) : RGB(0xFFFFFF)
    }

    private var color: AnyShapeStyle {
        switch paint {
        case let .tone(tone): AnyShapeStyle(ThemeColor(tone.role))
        case let .custom(color): AnyShapeStyle(color)
        }
    }

    private var ink: AnyShapeStyle {
        if look == .quiet { return AnyShapeStyle(ThemeColor.dim) }
        if look == .outlined {
            if case .tone(.neutral) = paint { return AnyShapeStyle(ThemeColor.text) }
            return color
        }
        guard filled else { return AnyShapeStyle(softInk.color) }
        switch paint {
        case .tone: return AnyShapeStyle(ThemeColor.onAccent)
        case let .custom(color):
            let c = color.resolve(in: environment)
            let luminance = 0.2126 * Double(c.linearRed) + 0.7152 * Double(c.linearGreen) + 0.0722 * Double(c.linearBlue)
            return AnyShapeStyle(Self.ink(onLuminance: luminance).color)
        }
    }

    /// The soft chip's text: the tone's or stored color, nudged toward the text color where it would read under
    /// 4.5:1 on its own tint (`Swatch.softInk`).
    private var softInk: RGB {
        let swatch = environment.sharedTheme.swatch(for: environment.colorScheme)
        switch paint {
        case let .tone(tone): return swatch.softInk(swatch[tone.role])
        case let .custom(color): return swatch.softInk(RGB(resolved: color.resolve(in: environment)))
        }
    }

    private var fill: AnyShapeStyle {
        switch look {
        case .outlined: AnyShapeStyle(ThemeColor.card)
        case .quiet: AnyShapeStyle(ThemeColor.field)
        case .standard: filled ? color : AnyShapeStyle(color.opacity(SoftTint.chip.opacity))
        }
    }

    public var body: some View {
        HStack(spacing: Space.xs) {
            if let systemImage { Image(systemName: systemImage).imageScale(.small).symbolRenderingMode(multicolor ? .multicolor : nil) }
            // A large chip is a row's main fact, so it shrinks before it truncates.
            if !iconOnly { Text(text).lineLimit(1).minimumScaleFactor(size == .large ? 0.5 : 1) }
            if let trailingSystemImage { Image(systemName: trailingSystemImage).imageScale(.small) }
        }
        .modifier(RoleFont(style: size.style, weight: look == .outlined ? .regular : .semibold,
                           family: size == .large && Self.isFigure(text) ? .figure : .plain))
        .monospacedDigit()
        .foregroundStyle(ink)
        .padding(.horizontal, size.horizontal)
        .padding(.vertical, size.vertical)
        .background(fill, in: Capsule(style: .circular))
        .overlay { if look == .outlined { Capsule(style: .circular).strokeBorder(ThemeColor.line, lineWidth: 1) } }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }
}

#Preview("Chips") {
    VStack(alignment: .leading, spacing: Space.s) {
        HStack { ForEach(Chip.Tone.allCases, id: \.self) { Chip(String(describing: $0).capitalized, tone: $0) } }
        HStack {
            Chip("Today", systemImage: "sun.max.fill", tone: .accent, filled: true)
            Chip("PR", systemImage: "trophy.fill", tone: .record)
            Chip("Genre", trailingSystemImage: "chevron.down", size: .large)
            Chip(systemImage: "arrow.triangle.2.circlepath", label: "Syncing", tone: .info)
        }
        HStack {
            Chip("Bug", color: RGB(0xD97BB0).color)
            Chip("Design", color: RGB(0x7FD6CF).color, filled: true)
            Chip("$42.10", tone: .done, filled: true, size: .large)
            Chip("$0.00", size: .large).quiet()
            Chip("Genre", trailingSystemImage: "chevron.down").outlined()
            Chip("55°/41°", systemImage: "cloud.sun.fill").multicolorSymbol()
        }
    }
    .padding(Space.l)
    .sharedTheme(.coinbox)
}
