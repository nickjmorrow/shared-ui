import SwiftUI

extension ColorRole {
    /// The platform's semantic color for a ground, separator or label role; nil for the accent and status roles,
    /// which always come from the theme's swatch. These follow light and dark, Increase Contrast and (on the Mac)
    /// the window's material on their own. The Watch has only the label colors: its grounds, separator and faint
    /// text come from the swatch's dark values, which are the system's own dark grays.
    var systemColor: Color? {
        #if os(watchOS)
        switch self {
        case .text: Color.primary
        case .dim: Color.secondary
        default: nil
        }
        #elseif canImport(UIKit)
        switch self {
        case .background, .bar: Color(uiColor: .systemBackground)
        case .card: Color(uiColor: .secondarySystemBackground)
        case .field: Color(uiColor: .tertiarySystemFill)
        case .raised: Color(uiColor: .secondarySystemFill)
        case .line: Color(uiColor: .separator)
        case .text: Color.primary
        case .dim: Color.secondary
        case .faint: Color(uiColor: .tertiaryLabel)
        default: nil
        }
        #else
        switch self {
        case .background: Color(nsColor: .textBackgroundColor)
        case .bar: Color(nsColor: .windowBackgroundColor)
        case .card: Color(nsColor: .controlBackgroundColor)
        case .field: Color(nsColor: .quaternaryLabelColor)
        case .raised: Color(nsColor: .unemphasizedSelectedContentBackgroundColor)
        case .line: Color(nsColor: .separatorColor)
        case .text: Color.primary
        case .dim: Color.secondary
        case .faint: Color(nsColor: .tertiaryLabelColor)
        default: nil
        }
        #endif
    }
}

public extension SharedTheme {
    /// An app's accent in one appearance: the accent, the top of the primary button's gradient (the accent itself
    /// unless given) and the text color on an accent fill.
    struct Accent: Sendable, Hashable {
        public var accent: RGB
        public var bright: RGB
        public var onAccent: RGB

        public init(_ accent: RGB, bright: RGB? = nil, on onAccent: RGB) {
            self.accent = accent
            self.bright = bright ?? accent
            self.onAccent = onAccent
        }
    }

    /// The roles a system theme leaves to the platform: every ground, the separator and the three text levels.
    static let platformRoles: Set<ColorRole> = [.background, .bar, .card, .field, .raised, .line, .text, .dim, .faint]

    /// A theme for an app that keeps the system look: grounds, separators and labels are the platform's semantic
    /// colors (so they follow Increase Contrast, light and dark, and each platform's own grays), and the app supplies
    /// only its accent. The accent and the status roles are fixed values: they don't change under Increase Contrast,
    /// so they are held to 4.5:1 against the system's standard grounds by `ThemeContrastTests`. Change a status
    /// value afterwards if the app has its own (`theme.dark.record = …`).
    /// `cardStyle: .outlined` gives cards a hairline edge: on the Mac the system's dark card color sits almost on
    /// the window's, so a dark screen of cards needs the edge to show them (Hecate).
    static func system(name: String, dark: Accent, light: Accent, titleDesign: TitleDesign = .standard,
                       figureDesign: TitleDesign = .standard, extras: [String: Extra] = [:],
                       cardStyle: CardStyle = .flat, controls: ControlLook = .standard) -> SharedTheme {
        var darkSwatch = systemDark, lightSwatch = systemLight
        (darkSwatch.accent, darkSwatch.accentBright, darkSwatch.onAccent) = (dark.accent, dark.bright, dark.onAccent)
        (lightSwatch.accent, lightSwatch.accentBright, lightSwatch.onAccent) = (light.accent, light.bright, light.onAccent)
        return SharedTheme(name: name, dark: darkSwatch, light: lightSwatch, titleDesign: titleDesign,
                           figureDesign: figureDesign, extras: extras, systemRoles: platformRoles, cardStyle: cardStyle,
                           controls: controls)
    }

    /// iOS's standard dark values for the platform roles, with secondary and faint text strengthened to pass the
    /// contrast tests. What a system theme's swatch answers for a platform role; the screen shows the system's color.
    private static let systemDark = Swatch(
        background: RGB(0x000000), bar: RGB(0x000000), card: RGB(0x1C1C1E),
        field: RGB(0x2C2C2E), raised: RGB(0x363638), line: RGB(0x38383A),
        text: RGB(0xFFFFFF), dim: RGB(0x939399), faint: RGB(0x696969),
        accent: RGB(0x0A84FF), accentBright: RGB(0x0A84FF), onAccent: RGB(0x000000),
        done: RGB(0x30D158), danger: RGB(0xFF453A), warning: RGB(0xFF9F0A), info: RGB(0x0A84FF), record: RGB(0xFFD60A))

    /// Light `warning` is an orange at hue 27 (`#B45100`, 4.57:1 on a card). An orange can't be lighter than this
    /// and stay 4.5:1 on a light card, so it is a burnt orange; iOS's own accessible orange (`#C93400`, used until
    /// 0.5.0) sits at hue 16 and read as an error red beside `danger`.
    private static let systemLight = Swatch(
        background: RGB(0xFFFFFF), bar: RGB(0xFFFFFF), card: RGB(0xF2F2F7),
        field: RGB(0xEEEEF0), raised: RGB(0xE5E5EA), line: RGB(0xC6C6C8),
        text: RGB(0x000000), dim: RGB(0x6B6B6E), faint: RGB(0x8A8A8A),
        accent: RGB(0x0040DD), accentBright: RGB(0x0040DD), onAccent: RGB(0xFFFFFF),
        done: RGB(0x207E39), danger: RGB(0xD70015), warning: RGB(0xB45100), info: RGB(0x0040DD), record: RGB(0x916600))
}

#Preview("System theme") {
    VStack(alignment: .leading, spacing: Space.m) {
        Card {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Monstera").textRole(.headline).foregroundStyle(ThemeColor.text)
                Text("Water every 9 days").textRole(.secondary).foregroundStyle(ThemeColor.dim)
                Chip("Due today", tone: .accent)
            }
        }
        Button("Water now") {}.buttonStyle(.primary)
        Button("Snooze") {}.buttonStyle(.secondary)
    }
    .padding(Space.l)
    .frame(maxHeight: .infinity, alignment: .top)
    .sharedTheme(.sprig)
}
