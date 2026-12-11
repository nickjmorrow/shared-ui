import SwiftUI

/// A color as a 24-bit sRGB value. Palettes are written in these so tests can check contrast; views never build one.
public struct RGB: Sendable, Hashable, CustomStringConvertible, Codable {
    public let hex: UInt32

    public init(_ hex: UInt32) { self.hex = hex & 0xFFFFFF }

    /// From text a person or a server stored: "#1F6F62", "1f6f62", the short "#2a8", or the same with an alpha
    /// after the color ("#1F6F62CC", "#2a8c", CSS order). The alpha is dropped: a stored color is drawn solid. nil when
    /// it isn't a color, so the caller picks the fallback: `RGB(hex: label.color)?.color ?? theme.color(.dim)`.
    public init?(hex text: String) {
        var digits = Substring(text.trimmingCharacters(in: .whitespacesAndNewlines))
        if digits.hasPrefix("#") { digits = digits.dropFirst() }
        guard digits.allSatisfy(\.isHexDigit) else { return nil }
        if digits.count == 4 || digits.count == 8 { digits = digits.dropLast(digits.count / 4) }
        if digits.count == 3 { digits = Substring(digits.map { "\($0)\($0)" }.joined()) }
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(value)
    }

    public var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    public var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    public var blue: Double { Double(hex & 0xFF) / 255 }

    public var description: String { "#" + String(format: "%06x", hex) }

    /// WCAG 2 relative luminance, 0 (black) to 1 (white).
    public var luminance: Double {
        func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2 contrast ratio between two colors, 1 to 21. Order does not matter.
    public func contrast(with other: RGB) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Black or white, whichever reads better on this color: the ink for a letter or symbol on a fill that is data
    /// (a source's badge, a label's swatch). Always at least 4.5:1.
    public var ink: RGB { luminance > 0.179 ? RGB(0x000000) : RGB(0xFFFFFF) }

    /// This color at `opacity` over `ground`, as the solid color the eye sees: for checking what a see-through fill
    /// does to contrast.
    public func blended(over ground: RGB, opacity: Double) -> RGB {
        func mix(_ a: Double, _ b: Double) -> UInt32 { UInt32(((a * opacity + b * (1 - opacity)) * 255).rounded()) }
        return RGB(mix(red, ground.red) << 16 | mix(green, ground.green) << 8 | mix(blue, ground.blue))
    }

    /// This color, or the first step from it toward `ink` (in twentieths) that reads at `minimum` on `ground`: text in
    /// a role's color over that role's own soft tint, which the tint itself pulls toward the text's color. Unchanged
    /// when it already reads; `ink` when nothing short of it does.
    public func readable(on ground: RGB, toward ink: RGB, minimum: Double = 4.5) -> RGB {
        guard contrast(with: ground) < minimum else { return self }
        for step in 1..<20 {
            let mixed = ink.blended(over: self, opacity: Double(step) / 20)
            if mixed.contrast(with: ground) >= minimum { return mixed }
        }
        return ink
    }

    /// A resolved SwiftUI color as 24-bit sRGB, for checking the contrast of a color that is data.
    public init(resolved color: Color.Resolved) {
        func byte(_ v: Float) -> UInt32 { UInt32((max(0, min(1, v)) * 255).rounded()) }
        self.init(byte(color.red) << 16 | byte(color.green) << 8 | byte(color.blue))
    }

    /// The value as a SwiftUI color, for a color that is data (a label's stored color, a chart stop computed from the
    /// theme's numbers). A theme's own colors are drawn with `ThemeColor` and `ThemeExtra`, never through this.
    public var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: 1) }
}

#if canImport(UIKit)
import UIKit

public extension RGB {
    /// For UIKit code that can't take a SwiftUI style (attributed text, a text view). Get the value from the theme:
    /// `SharedTheme.grimoire.swatch(for: scheme)[.text].platformColor`.
    var platformColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }
}

#elseif canImport(AppKit)
import AppKit

public extension RGB {
    /// For AppKit code that can't take a SwiftUI style (attributed text, a text view). Get the value from the theme:
    /// `SharedTheme.grimoire.swatch(for: scheme)[.text].platformColor`.
    var platformColor: NSColor { NSColor(srgbRed: red, green: green, blue: blue, alpha: 1) }
}
#endif

/// A color in a look file (looks/*.json) is "#rrggbb".
public extension RGB {
    init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard let rgb = RGB(hex: text) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "not a color: \(text)"))
        }
        self = rgb
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
