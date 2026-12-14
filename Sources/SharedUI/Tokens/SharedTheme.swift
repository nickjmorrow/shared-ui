import CoreText
import SwiftUI
import Synchronization

/// What a color is for. Views ask for a role, never a value, so every app and both appearances stay consistent.
public enum ColorRole: String, CaseIterable, Sendable, Codable {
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
public struct Swatch: Sendable, Hashable, Codable {
    public var background, bar, card, field, raised, line: RGB
    public var text, dim, faint: RGB
    public var accent, accentBright, onAccent: RGB
    public var done, danger, warning, info, record: RGB
    /// The fill of a primary button while it is pressed, for a theme that darkens it. Nil draws the accent, as
    /// every theme did before this existed. It carries `onAccent`, so it is held to the same 4.5:1.
    public var accentPressed: RGB?
    /// What a pressed primary button is filled with: `accentPressed`, else the accent.
    public var pressedAccent: RGB { accentPressed ?? accent }

    public init(background: RGB, bar: RGB, card: RGB, field: RGB, raised: RGB, line: RGB,
                text: RGB, dim: RGB, faint: RGB,
                accent: RGB, accentBright: RGB, onAccent: RGB,
                done: RGB, danger: RGB, warning: RGB, info: RGB, record: RGB, accentPressed: RGB? = nil) {
        self.background = background; self.bar = bar; self.card = card; self.field = field; self.raised = raised; self.line = line
        self.text = text; self.dim = dim; self.faint = faint
        self.accent = accent; self.accentBright = accentBright; self.onAccent = onAccent
        self.done = done; self.danger = danger; self.warning = warning; self.info = info; self.record = record
        self.accentPressed = accentPressed
    }

    /// The text color for `color` on its own `tint` over any of the `grounds` it may sit on: `color` itself where it
    /// reads at 4.5:1 on each, else nudged toward the text color until it does. What a soft `Chip` and an on
    /// `FilterChip` draw their label in, because a role that reads on a card can miss once its own tint is behind it.
    public func softInk(_ color: RGB, tint: SoftTint = .chip, over grounds: [ColorRole] = [.card, .background]) -> RGB {
        grounds.reduce(color) { ink, ground in
            ink.readable(on: color.blended(over: self[ground], opacity: tint.opacity), toward: text)
        }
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
public struct SharedTheme: Sendable, Hashable, Codable {
    /// A font design for titles or figures.
    public enum TitleDesign: String, Sendable, Hashable, Codable { case standard, serif, rounded, monospaced }

    /// A color only one app needs, beyond the shared roles: a kind tint, a highlight, a chart stop. It lives in the
    /// theme so its values sit in the look files with the rest and get a contrast check; read it with `ThemeExtra`.
    public struct Extra: Sendable, Hashable, Codable {
        public var dark: RGB
        /// nil means the dark value is used in both appearances.
        public var light: RGB?
        /// true for a fill other things sit on (a highlight, a code block's ground); false for something drawn on a
        /// card (an icon, a dot, a tag's text), which must reach 3:1 there.
        public var isSurface: Bool
        /// The name of another extra this one is drawn on instead of a card (a widget plate's ground): it must reach
        /// 3:1 there.
        public var on: String?
        /// 1 unless the color is drawn see-through (a wash over text, a tint over a photo). Below 1 it is checked as a
        /// surface is: nothing is promised about reading it as text.
        public var opacity: Double

        public init(dark: RGB, light: RGB? = nil, isSurface: Bool = false, on: String? = nil, opacity: Double = 1) {
            self.dark = dark
            self.light = light
            self.isSurface = isSurface
            self.on = on
            self.opacity = opacity
        }

        public func rgb(for scheme: ColorScheme) -> RGB { scheme == .light ? light ?? dark : dark }
    }

    /// A font family for titles in place of a system design, by PostScript name: Almanac's Libre Caslon Display.
    /// A face the app bundles (add the font files to the app target and list them under `UIAppFonts`, or
    /// `ATSApplicationFontsPath` on the Mac) names a `fallback` that ships with the system, drawn wherever the
    /// bundled font isn't registered: a widget that doesn't carry it, a preview, a build without the file.
    public struct TitleFace: Sendable, Hashable, Codable {
        public var regular: String
        /// The face for semibold and medium: the title roles. Without one they draw in `bold`.
        public var semibold: String?
        public var bold: String
        /// The system face to draw when `regular` isn't registered. `(regular, semibold, bold)` PostScript names.
        public var fallbackRegular: String?
        public var fallbackSemibold: String?
        public var fallbackBold: String?

        public init(regular: String, semibold: String? = nil, bold: String, fallbackRegular: String? = nil,
                    fallbackSemibold: String? = nil, fallbackBold: String? = nil) {
            self.regular = regular
            self.semibold = semibold
            self.bold = bold
            self.fallbackRegular = fallbackRegular
            self.fallbackSemibold = fallbackSemibold
            self.fallbackBold = fallbackBold
        }

        /// The PostScript name to draw at a weight: the face itself when it is registered (or has no fallback), the
        /// fallback otherwise. Semibold and medium take `semibold` when there is one; heavier weights take `bold`.
        public func name(weight: Font.Weight, isRegistered: (String) -> Bool = FontRegistry.isRegistered) -> String {
            let registered = fallbackRegular == nil || isRegistered(regular)
            if [Font.Weight.regular, .light, .thin, .ultraLight].contains(weight) {
                return registered ? regular : fallbackRegular ?? regular
            }
            if let semibold, weight == .medium || weight == .semibold {
                return registered ? semibold : fallbackSemibold ?? fallbackBold ?? fallbackRegular ?? semibold
            }
            return registered ? bold : fallbackBold ?? fallbackRegular ?? bold
        }

        /// The regular face, or the bold one: `name(weight:)` for just the two.
        public func name(bold wantsBold: Bool, isRegistered: (String) -> Bool = FontRegistry.isRegistered) -> String {
            name(weight: wantsBold ? .bold : .regular, isRegistered: isRegistered)
        }
    }

    /// A theme's own `ThemeOverlay.band`: a color at an opacity, in place of the line color at 45%.
    public struct BandTint: Sendable, Hashable, Codable {
        public var color: RGB
        public var opacity: Double

        public init(_ color: RGB, opacity: Double) {
            self.color = color
            self.opacity = opacity
        }
    }

    /// How a theme draws `Card`, `.cardSurface(…)` and their densities in one appearance.
    public enum CardStyle: String, Sendable, Hashable, CaseIterable, Codable {
        /// A fill of the card color and nothing else: most dark themes.
        case flat
        /// The card color with a 1 pt outline in the line color and a faint shadow (the text color at 4%, 2 pt blur,
        /// 1 pt down): paper on a light ground, where a white card on ivory needs an edge.
        case outlined
        /// A pale see-through fill with a hairline of the same tint and larger corners, as the theme's `glass`
        /// describes (Forge's Studio Glass). Needs `glass`; under Reduce Transparency it draws as an opaque card
        /// outlined in the line color.
        case glass

        /// The shadow's opacity, blur radius and drop; all zero for `.flat` and `.glass`.
        public var shadow: (opacity: Double, radius: CGFloat, y: CGFloat) { self == .outlined ? (0.04, 2, 1) : (0, 0, 0) }
        public var borderWidth: CGFloat { self == .flat ? 0 : 1 }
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
    /// A named font for the title roles and `.titleFace(_:)`, used instead of `titleDesign` when set.
    public var titleFace: TitleFace?
    /// The roles drawn with the platform's own semantic colors (grounds, separators, labels) instead of the swatch's
    /// values, so they follow Increase Contrast and the system's appearance. Empty for a theme with its own palette;
    /// `SharedTheme.system(…)` fills it. The swatch still holds a close fixed value for each, for the contrast tests
    /// and for code that needs a number.
    public var systemRoles: Set<ColorRole>
    /// How cards draw in dark, and in light when `lightCardStyle` is nil.
    public var cardStyle: CardStyle
    /// How cards draw in light, when that differs from dark: Almanac's cards are flat on black and outlined on ivory.
    public var lightCardStyle: CardStyle?
    /// The theme's own band tint in dark (and in light when `lightBand` is nil); nil is the line color at 45%.
    public var band: BandTint?
    /// The band tint in light, when it differs from dark.
    public var lightBand: BandTint?
    /// How cards, tiles and primary buttons draw where the card style is `.glass`.
    public var glass: Glass?
    /// The screen ground in dark mode in place of the flat background color: a gradient and an accent glow.
    public var ambient: Ambient?
    /// How the theme draws menu chips, dropdowns, the filter bar, sort menus, segmented controls and table chrome.
    public var controls: ControlLook
    /// The smallest base size a text role takes under this theme, in points; nil keeps the platform's sizes. Hecate's
    /// 11 lifts the Mac's 10 pt footnote, caption, fine and label roles. Dynamic Type and the app's text scale still
    /// apply on top.
    public var textFloor: CGFloat?

    public init(name: String, dark: Swatch, light: Swatch? = nil, titleDesign: TitleDesign = .standard,
                figureDesign: TitleDesign = .standard, extras: [String: Extra] = [:], titleFace: TitleFace? = nil,
                systemRoles: Set<ColorRole> = [], cardStyle: CardStyle = .flat, lightCardStyle: CardStyle? = nil,
                band: BandTint? = nil, lightBand: BandTint? = nil, glass: Glass? = nil, ambient: Ambient? = nil,
                controls: ControlLook = .standard, textFloor: CGFloat? = nil) {
        self.name = name
        self.dark = dark
        self.light = light
        self.titleDesign = titleDesign
        self.figureDesign = figureDesign
        self.extras = extras
        self.titleFace = titleFace
        self.systemRoles = systemRoles
        self.cardStyle = cardStyle
        self.lightCardStyle = lightCardStyle
        self.band = band
        self.lightBand = lightBand
        self.glass = glass
        self.ambient = ambient
        self.controls = controls
        self.textFloor = textFloor
    }

    /// What `ThemeOverlay.band` draws in an appearance: the theme's own tint, or its line color at 45%.
    public func bandTint(for scheme: ColorScheme) -> BandTint {
        let own = scheme == .light && !isDarkOnly ? lightBand ?? band : band
        return own ?? BandTint(swatch(for: scheme).line, opacity: ThemeOverlay.band.opacity)
    }

    /// true when the theme sets its own band in either appearance.
    public var hasOwnBand: Bool { band != nil || lightBand != nil }

    /// How cards draw in an appearance. A dark-only theme always answers its dark style.
    public func cardStyle(for scheme: ColorScheme) -> CardStyle {
        scheme == .light && !isDarkOnly ? lightCardStyle ?? cardStyle : cardStyle
    }

    /// true when the theme's grounds and labels are the platform's (`SharedTheme.system(…)`).
    public var usesSystemColors: Bool { !systemRoles.isEmpty }

    public var isDarkOnly: Bool { light == nil }

    public func swatch(for scheme: ColorScheme) -> Swatch { scheme == .light ? light ?? dark : dark }

    /// The value of one of the theme's own colors, or nil if the theme has none by that name. For code that needs the
    /// numbers (a color ramp, a text view's attributes); views use `ThemeExtra`.
    public func extra(_ name: String, for scheme: ColorScheme) -> RGB? {
        guard let extra = extras[name] else { return nil }
        return isDarkOnly ? extra.dark : extra.rgb(for: scheme)
    }
}

public extension SharedTheme {
    /// A text-on-fill pair every theme must reach, as a WCAG 2 ratio.
    struct ContrastPair: Sendable, CustomStringConvertible {
        public let fg: ColorRole, bg: ColorRole, minimum: Double
        public var description: String { "\(fg) on \(bg) ≥ \(minimum)" }
    }

    static let contrastPairs: [ContrastPair] = [
        ContrastPair(fg: .text, bg: .background, minimum: 7),
        ContrastPair(fg: .text, bg: .card, minimum: 7),
        ContrastPair(fg: .text, bg: .raised, minimum: 4.5),
        ContrastPair(fg: .dim, bg: .background, minimum: 4.5),
        ContrastPair(fg: .dim, bg: .card, minimum: 4.5),
        ContrastPair(fg: .dim, bg: .field, minimum: 4.5),
        ContrastPair(fg: .faint, bg: .card, minimum: 3),
        ContrastPair(fg: .accent, bg: .card, minimum: 4.5),
        ContrastPair(fg: .accent, bg: .field, minimum: 4.5),
        ContrastPair(fg: .onAccent, bg: .accent, minimum: 4.5),
        ContrastPair(fg: .onAccent, bg: .accentBright, minimum: 4.5),
        ContrastPair(fg: .done, bg: .card, minimum: 4.5),
        ContrastPair(fg: .danger, bg: .card, minimum: 4.5),
        ContrastPair(fg: .warning, bg: .card, minimum: 4.5),
        ContrastPair(fg: .warning, bg: .background, minimum: 4.5),
        ContrastPair(fg: .info, bg: .card, minimum: 4.5),
        ContrastPair(fg: .record, bg: .card, minimum: 4.5),
    ]

    /// Every contrast minimum this theme misses, one line each; empty when it is readable. The tests run this on the
    /// built-in themes. An app that builds a theme at run time (from a file the user edits: `RGB(hex:)` for each
    /// value, then `SharedTheme(name:dark:light:)`) runs it before `.sharedTheme(_:)` and falls back to its built-in
    /// theme, or shows the lines, when it isn't empty.
    func contrastProblems() -> [String] {
        let swatches = [("dark", dark)] + (light.map { [("light", $0)] } ?? [])
        return swatches.flatMap { label, swatch in
            let pressed = swatch.onAccent.contrast(with: swatch.pressedAccent)
            return Self.contrastPairs.compactMap { pair in
                let ratio = swatch[pair.fg].contrast(with: swatch[pair.bg])
                return ratio >= pair.minimum ? nil : "\(name) \(label): \(pair) failed at \((ratio * 100).rounded() / 100)"
            } + (pressed >= 4.5 ? [] : ["\(name) \(label): onAccent on accentPressed ≥ 4.5 failed at \((pressed * 100).rounded() / 100)"])
        }
    }
}

public extension SharedTheme {
    /// The theme drawn wherever no `.sharedTheme(_:)` or `.themeOnly(_:)` reaches: a widget's `containerBackground`,
    /// a toolbar item or popover on some platforms, a new Mac window. Midnight Sun until the app sets it, which every
    /// app does once, before any view is drawn: in its `App`'s `init()`, and in each extension's entry point (the
    /// widget bundle's `init()`, a share view controller's `viewDidLoad`):
    ///
    /// ```swift
    /// @main struct SprigApp: App {
    ///     init() { SharedTheme.appDefault = .sprig }
    /// }
    /// ```
    ///
    /// Without it, a role read in those places draws Midnight Sun's value and one of the app's extras draws magenta.
    static var appDefault: SharedTheme {
        get {
            // A stock theme is found again in the current look by name; one the app changed itself is kept as it is.
            let stored = appDefaultStore.withLock { $0 }
            guard SharedLook.standard.theme(matching: stored) == stored else { return stored }
            return SharedLook.current.theme(matching: stored)
        }
        set { appDefaultStore.withLock { $0 = newValue } }
    }
}

private let appDefaultStore = Mutex<SharedTheme>(.midnightSun)

private struct SharedThemeKey: EnvironmentKey {
    static var defaultValue: SharedTheme { SharedTheme.appDefault }
}

extension EnvironmentValues {
    /// The theme `ThemeColor` and the components read: the nearest `.sharedTheme(_:)` or `.themeOnly(_:)` above,
    /// else `SharedTheme.appDefault`.
    public var sharedTheme: SharedTheme {
        get { self[SharedThemeKey.self] }
        set { self[SharedThemeKey.self] = newValue }
    }

    /// Multiplies the size of every text role, chip and button label below. 1 unless the app sets it: for an app's
    /// own text zoom (Practice's on the Mac), on top of the reader's Dynamic Type size.
    @Entry public var sharedTextScale: CGFloat = 1

    /// The size table text roles use: the platform's, or the Mac's everywhere for dense chrome.
    @Entry public var sharedTextDensity: TextDensity = .standard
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

/// Whether a font is registered with the system by PostScript name: how a bundled title face falls back.
public enum FontRegistry {
    private static let known = KnownFonts()

    /// true when the font can be drawn: installed on the system, registered by the app, or one SharedUI carries
    /// (registered for this process the first time a font isn't found).
    public static func isRegistered(_ postScriptName: String) -> Bool { known.contains(postScriptName) }

    /// The fonts SharedUI carries (Libre Caslon Display, SIL Open Font License; the licence is beside the file),
    /// registered for this process. Called on its own the first time a font isn't found; an app never needs to
    /// list them under `UIAppFonts` or `ATSApplicationFontsPath`. Safe to call more than once.
    public static func registerBundledFonts() { bundled.register() }

    /// The URLs of the fonts SharedUI carries.
    public static var bundledFontURLs: [URL] {
        let folder = Bundle.module.resourceURL?.appendingPathComponent("Fonts")
        let files = folder.flatMap { try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil) } ?? []
        return files.filter { ["ttf", "otf"].contains($0.pathExtension.lowercased()) }
    }

    private static let bundled = BundledFonts()

    private final class BundledFonts: @unchecked Sendable {
        private let lock = NSLock()
        private var done = false

        func register() {
            lock.lock()
            defer { lock.unlock() }
            guard !done else { return }
            done = true
            for url in FontRegistry.bundledFontURLs {
                // Already registered (by the app, or another copy of the package) is not an error worth reporting.
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    /// Remembers the fonts found, so text doesn't ask the system on every draw. A font that wasn't there is asked
    /// for again, because an app may register its fonts after the first view is built.
    private final class KnownFonts: @unchecked Sendable {
        private let lock = NSLock()
        private var found: Set<String> = []

        func contains(_ name: String) -> Bool {
            lock.lock()
            defer { lock.unlock() }
            if found.contains(name) { return true }
            func exists() -> Bool {
                let font = CTFontCreateWithName(name as CFString, 12, nil)
                return (CTFontCopyPostScriptName(font) as String).caseInsensitiveCompare(name) == .orderedSame
            }
            guard exists() || { FontRegistry.registerBundledFonts(); return exists() }() else { return false }
            found.insert(name)
            return true
        }
    }
}
