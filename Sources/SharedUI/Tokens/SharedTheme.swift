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
    case warning        // needs attention but isn't an error: "plan is short", "running low"
    case info
    case record         // personal bests and other rare highlights
}

/// One appearance's values for every role.
public struct Swatch: Sendable, Hashable {
    public var background, bar, card, field, raised, line: RGB
    public var text, dim, faint: RGB
    public var accent, accentBright, onAccent: RGB
    public var done, danger, warning, info, record: RGB

    public init(background: RGB, bar: RGB, card: RGB, field: RGB, raised: RGB, line: RGB,
                text: RGB, dim: RGB, faint: RGB,
                accent: RGB, accentBright: RGB, onAccent: RGB,
                done: RGB, danger: RGB, warning: RGB, info: RGB, record: RGB) {
        self.background = background; self.bar = bar; self.card = card; self.field = field; self.raised = raised; self.line = line
        self.text = text; self.dim = dim; self.faint = faint
        self.accent = accent; self.accentBright = accentBright; self.onAccent = onAccent
        self.done = done; self.danger = danger; self.warning = warning; self.info = info; self.record = record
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
        case .warning: warning
        case .info: info
        case .record: record
        }
    }
}

/// An app's look: its colors in dark and (optionally) light, and the design of its titles and figures.
/// Set it once at the root with `.sharedTheme(_:)`; everything below reads it from the environment.
public struct SharedTheme: Sendable, Hashable {
    /// A font design for titles or figures.
    public enum TitleDesign: Sendable, Hashable { case standard, serif, rounded, monospaced }

    /// A color only one app needs, beyond the shared roles: a kind tint, a highlight, a chart stop. It lives in the
    /// theme so its values sit in Themes.swift with the rest and get a contrast check; read it with `ThemeExtra`.
    public struct Extra: Sendable, Hashable {
        public var dark: RGB
        /// nil means the dark value is used in both appearances.
        public var light: RGB?
        /// true for a fill other things sit on (a highlight, a code block's ground); false for something drawn on a
        /// card (an icon, a dot, a tag's text), which must reach 3:1 there.
        public var isSurface: Bool

        public init(dark: RGB, light: RGB? = nil, isSurface: Bool = false) {
            self.dark = dark
            self.light = light
            self.isSurface = isSurface
        }

        public func rgb(for scheme: ColorScheme) -> RGB { scheme == .light ? light ?? dark : dark }
    }

    public var name: String
    public var dark: Swatch
    /// nil means the app is dark only: `.sharedTheme(_:)` then forces dark mode.
    public var light: Swatch?
    /// The design of `.display` and `.title` text.
    public var titleDesign: TitleDesign
    /// The design of the figure roles (`.figureSmall`, `.figure`, `.figureMedium`, `.figureLarge`), e.g. rounded money figures.
    public var figureDesign: TitleDesign
    /// The app's own colors by name, beyond the shared roles. Views read them with `ThemeExtra("name")`.
    public var extras: [String: Extra]

    public init(name: String, dark: Swatch, light: Swatch? = nil, titleDesign: TitleDesign = .standard,
                figureDesign: TitleDesign = .standard, extras: [String: Extra] = [:]) {
        self.name = name
        self.dark = dark
        self.light = light
        self.titleDesign = titleDesign
        self.figureDesign = figureDesign
        self.extras = extras
    }

    public var isDarkOnly: Bool { light == nil }

    public func swatch(for scheme: ColorScheme) -> Swatch { scheme == .light ? light ?? dark : dark }

    /// The value of one of the theme's own colors, or nil if the theme has none by that name. For code that needs the
    /// numbers (a color ramp, a text view's attributes); views use `ThemeExtra`.
    public func extra(_ name: String, for scheme: ColorScheme) -> RGB? {
        guard let extra = extras[name] else { return nil }
        return isDarkOnly ? extra.dark : extra.rgb(for: scheme)
    }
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
        case .monospaced: .monospaced
        }
    }
}
