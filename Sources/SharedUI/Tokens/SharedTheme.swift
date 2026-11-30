import SwiftUI

/// What a color is for. Views ask for a role, never a value, so every app and both appearances stay consistent.
public enum ColorRole: String, CaseIterable, Sendable {
    // Surfaces, darkest to lightest in dark mode
    case background     // screens
    case bar            // bars and sheets
    case card           // grouped content: cards, list rows
    case field          // inputs and secondary buttons
    case raised         // pressed and selected fills
    case line           // separators and outlines

    // Text
    case text           // body text, 7:1 on a card
    case dim            // secondary text and placeholders, 4.5:1 on a card
    case faint          // decoration and disabled states only, never text someone has to read (3:1)

    // The one accent: things you can act on
    case accent
    case accentBright   // the top of the primary button's gradient, hover
    case onAccent       // text and icons on an accent fill

    // Status
    case done
    case danger
    case info
    case record         // personal bests and other rare highlights
}

/// One appearance's values for every role.
public struct Swatch: Sendable, Hashable {
    public var background, bar, card, field, raised, line: RGB
    public var text, dim, faint: RGB
    public var accent, accentBright, onAccent: RGB
    public var done, danger, info, record: RGB

    public init(background: RGB, bar: RGB, card: RGB, field: RGB, raised: RGB, line: RGB,
                text: RGB, dim: RGB, faint: RGB,
                accent: RGB, accentBright: RGB, onAccent: RGB,
                done: RGB, danger: RGB, info: RGB, record: RGB) {
        self.background = background; self.bar = bar; self.card = card; self.field = field; self.raised = raised; self.line = line
        self.text = text; self.dim = dim; self.faint = faint
        self.accent = accent; self.accentBright = accentBright; self.onAccent = onAccent
        self.done = done; self.danger = danger; self.info = info; self.record = record
    }

    public subscript(role: ColorRole) -> RGB {
        switch role {
        case .background: background
        case .bar: bar
        case .card: card
        case .field: field
        case .raised: raised
        case .line: line
        case .text: text
        case .dim: dim
        case .faint: faint
        case .accent: accent
        case .accentBright: accentBright
        case .onAccent: onAccent
        case .done: done
        case .danger: danger
        case .info: info
        case .record: record
        }
    }
}

/// An app's look: its colors in dark and (optionally) light, and the design of its titles.
/// Set it once at the root with `.sharedTheme(_:)`; everything below reads it from the environment.
public struct SharedTheme: Sendable, Hashable {
    public enum TitleDesign: Sendable, Hashable { case standard, serif, rounded }

    public var name: String
    public var dark: Swatch
    /// nil means the app is dark only: `.sharedTheme(_:)` then forces dark mode.
    public var light: Swatch?
    public var titleDesign: TitleDesign

    public init(name: String, dark: Swatch, light: Swatch? = nil, titleDesign: TitleDesign = .standard) {
        self.name = name
        self.dark = dark
        self.light = light
        self.titleDesign = titleDesign
    }

    public var isDarkOnly: Bool { light == nil }

    public func swatch(for scheme: ColorScheme) -> Swatch { scheme == .light ? light ?? dark : dark }
}

extension EnvironmentValues {
    /// The theme `ThemeColor` and the components read. Midnight Sun until an app sets its own.
    @Entry public var sharedTheme: SharedTheme = .midnightSun
}

extension SharedTheme.TitleDesign {
    var font: Font.Design {
        switch self {
        case .standard: .default
        case .serif: .serif
        case .rounded: .rounded
        }
    }
}
