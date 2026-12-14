import SwiftUI

/// What a piece of text is. Each role is a Dynamic Type text style, so it grows with the reader's text size.
public enum TextRole: String, CaseIterable, Sendable {
    case display        // one per screen at most: "Workout saved"
    case title          // screen and sheet titles drawn in content
    case titleSmall     // group, column and window names in the title face, at heading size
    case headline       // card and row titles
    case body           // reading text
    case callout        // a line a step under body: a row's value, a dense list's main text
    case secondary      // supporting lines under a title
    case footnote       // explanations under a control
    case caption        // metadata: dates, counts
    case columnHeader   // a table's column names: semibold caption, not capitals
    case fine           // the smallest text there is (11 pt on iPhone): a dense grid's cell text, a chart's axis
    case label          // small capitals over a group: "NEW RECORDS"
    case figureSmall    // small numbers and ids beside text: "4 open / 7" (caption size, tabular digits)
    case figureFootnote // numbers in a footnote-sized line
    case figureSecondary // numbers in a supporting line (subheadline size)
    case figureCallout  // numbers in a callout-sized row
    case figure         // numbers that change: weights, money, timers (tabular digits)
    case figureMedium   // summary figures: totals in a header ("In / Out / Net")
    case figureLarge    // the one big number on a screen
    case figureHero     // the amount being typed on a keypad screen: 52 pt bold, growing with large title

    public var style: Font.TextStyle {
        switch self {
        case .display, .figureHero: .largeTitle
        case .title: .title2
        case .titleSmall, .figureMedium: .title3
        case .headline: .headline
        case .body, .figure: .body
        case .callout, .figureCallout: .callout
        case .secondary, .figureSecondary: .subheadline
        case .footnote, .figureFootnote: .footnote
        case .caption, .columnHeader, .figureSmall: .caption
        case .fine, .label: .caption2
        case .figureLarge: .title
        }
    }

    public var weight: Font.Weight {
        switch self {
        case .display, .figureHero: .bold
        case .title, .titleSmall, .headline, .columnHeader, .label, .figureMedium, .figureLarge: .semibold
        default: .regular
        }
    }

    /// Titles take the theme's title design (serif for some apps) or its title face.
    public var isTitle: Bool { self == .display || self == .title || self == .titleSmall }

    /// Figures take the theme's figure design (rounded for some apps) and tabular digits. Everything else stays in the system face.
    public var isFigure: Bool { rawValue.hasPrefix("figure") }

    /// The role's point size at the reader's default text size on this platform. Most roles are their text style's
    /// size; `.figureHero` has its own.
    public var baseSize: CGFloat { size(in: .standard) }

    /// The role's point size at the default text size under a density.
    public func size(in density: TextDensity) -> CGFloat { self == .figureHero ? 52 : style.baseSize(in: density) }

    var isFixedBase: Bool { self == .figureHero }
}

extension TextRole {
    /// The font design this role takes under `theme`.
    public func design(in theme: SharedTheme) -> Font.Design {
        if isTitle { return theme.titleDesign.font }
        if isFigure { return theme.figureDesign.font }
        return .default
    }
}

/// How large text roles are set. Set it with `.sharedTextDensity(_:)`.
public enum TextDensity: Sendable, Hashable, CaseIterable {
    /// The platform's own sizes: body is 17 pt on iPhone and 13 pt on the Mac.
    case standard
    /// The Mac's sizes on every platform (body 13, callout 12, secondary 11, title 17), never under 11 pt on iPhone:
    /// for dense chrome such as a sidebar, a pane bar or a command palette. Not for reading text.
    case compact
}

extension Font.TextStyle {
    /// Apple's size for the style at the default text size (Large on iOS; the Mac has one size).
    func baseSize(in density: TextDensity) -> CGFloat {
        #if os(macOS)
        macSize
        #else
        density == .compact ? max(11, macSize) : phoneSize
        #endif
    }

    /// The Mac's size for the style. Internal so the design reference can list both platforms.
    var macSize: CGFloat {
        switch self {
        case .largeTitle: 26
        case .title: 22
        case .title2: 17
        case .title3: 15
        case .headline, .body: 13
        case .callout: 12
        case .subheadline: 11
        case .footnote, .caption, .caption2: 10
        default: 13
        }
    }

    /// The iPhone's size for the style at the default text size.
    var phoneSize: CGFloat {
        switch self {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        default: 17
        }
    }
}

/// The one place a font is built, for text roles, chips and button labels. It is the plain system text style unless
/// the app set a text scale or density, the role has its own base size or the theme names a title face; then the
/// size is the base scaled by Dynamic Type (`@ScaledMetric`) and the app's text scale.
struct RoleFont: ViewModifier {
    enum Family { case plain, title, figure }

    @Environment(\.sharedTheme) private var theme
    @Environment(\.sharedTextScale) private var scale
    @Environment(\.sharedTextDensity) private var density
    /// Dynamic Type's growth for this text style, as hundredths: 100 at the default text size.
    @ScaledMetric private var growth: CGFloat
    let style: Font.TextStyle
    let weight: Font.Weight
    let family: Family
    let fixedBase: CGFloat?

    init(style: Font.TextStyle, weight: Font.Weight, family: Family = .plain, baseSize: CGFloat? = nil) {
        self.style = style
        self.weight = weight
        self.family = family
        fixedBase = baseSize
        _growth = ScaledMetric(wrappedValue: 100, relativeTo: style)
    }

    init(_ role: TextRole, weight: Font.Weight? = nil) {
        self.init(style: role.style, weight: weight ?? role.weight, family: role.isTitle ? .title : role.isFigure ? .figure : .plain,
                  baseSize: role.isFixedBase ? role.baseSize : nil)
    }

    /// The size at the default text size: the role's own base, else its style's under the density, never under the
    /// theme's text floor.
    static func base(_ style: Font.TextStyle, fixed: CGFloat?, density: TextDensity, floor: CGFloat?) -> CGFloat {
        max(fixed ?? style.baseSize(in: density), floor ?? 0)
    }

    private var base: CGFloat { Self.base(style, fixed: fixedBase, density: density, floor: theme.textFloor) }

    /// true when the theme's floor lifts this role above its style's size, so the font needs an explicit size.
    private var isFloored: Bool { base > (fixedBase ?? style.baseSize(in: density)) }

    private var size: CGFloat { base * growth / 100 * scale }

    private var font: Font {
        if family == .title, let face = theme.titleFace {
            return .custom(face.name(weight: weight), fixedSize: size)
        }
        let design: Font.Design = switch family {
        case .plain: .default
        case .title: theme.titleDesign.font
        case .figure: theme.figureDesign.font
        }
        if fixedBase != nil || scale != 1 || density != .standard || isFloored {
            return .system(size: size, weight: weight, design: design)
        }
        return .system(style, design: design, weight: weight)
    }

    func body(content: Content) -> some View {
        content.font(family == .figure ? font.monospacedDigit() : font)
    }
}

private struct TextRoleModifier: ViewModifier {
    let role: TextRole
    var weight: Font.Weight?

    func body(content: Content) -> some View {
        if role == .label {
            content.modifier(RoleFont(role, weight: weight)).textCase(.uppercase).tracking(1.2)
        } else {
            content.modifier(RoleFont(role, weight: weight))
        }
    }
}

public extension View {
    /// Sets the font for a text role. Color is separate: `.foregroundStyle(ThemeColor.dim)`.
    func textRole(_ role: TextRole) -> some View { modifier(TextRoleModifier(role: role)) }

    /// A text role at another weight, for the line that must stand out among lines of the same role: a semibold
    /// date in a list of dates (`.textRole(.secondary, weight: .semibold)`), a bold timer
    /// (`.textRole(.figureLarge, weight: .bold)`). The role still decides size, design and tabular digits.
    func textRole(_ role: TextRole, weight: Font.Weight) -> some View { modifier(TextRoleModifier(role: role, weight: weight)) }

    /// The theme's title face at a size of its own that still grows with Dynamic Type like `style`: a calendar's
    /// 24 pt month title that must be the same size on iPhone and the Mac. `size` is the size at the reader's
    /// default text size. Prefer a title role or `.titleFace(_:)`; this is for a layout drawn to fixed measures.
    func titleFace(size: CGFloat, relativeTo style: Font.TextStyle, bold: Bool = true) -> some View {
        modifier(RoleFont(style: style, weight: bold ? .semibold : .regular, family: .title, baseSize: size))
    }

    /// The theme's title face (its serif, or a named face such as Almanac's Baskerville) at any text style, for
    /// the places a title role doesn't fit: a calendar's day numbers, a sidebar's group names. `bold: false` is the
    /// regular weight. Prefer `.textRole(.title)`, `.titleSmall` or `.display` where one fits.
    func titleFace(_ style: Font.TextStyle, bold: Bool = true) -> some View {
        modifier(RoleFont(style: style, weight: bold ? .semibold : .regular, family: .title))
    }

    /// Multiplies every text role, chip and button label below by `scale`, on top of Dynamic Type: an app's own
    /// text zoom. Set it at the root; 1 is no change.
    func sharedTextScale(_ scale: CGFloat) -> some View { environment(\.sharedTextScale, scale) }

    /// Sets how large text roles, chips and button labels are below: `.compact` is the Mac's sizes on every
    /// platform, for dense chrome. They still grow with Dynamic Type.
    func sharedTextDensity(_ density: TextDensity) -> some View { environment(\.sharedTextDensity, density) }
}

public extension Font {
    /// A fixed-size font for a drawing that is scaled as a whole: a widget plate laid out on a design grid, an
    /// engraved dial. It does not follow Dynamic Type, so never use it for a screen's text; that is `.textRole`.
    static func drawing(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        .system(size: size, weight: weight, design: design)
    }
}

#Preview("Text roles") {
    ScrollView {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(TextRole.allCases, id: \.self) { role in
                Text(role.isFigure ? "1,234.50" : role.rawValue.capitalized)
                    .textRole(role)
                    .foregroundStyle(ThemeColor.text)
            }
        }
        .padding(Space.l)
    }
    .sharedTheme(.coinbox)
}

#Preview("Title face and text scale") {
    VStack(alignment: .leading, spacing: Space.s) {
        Text("November").textRole(.display)
        Text("Friday").textRole(.titleSmall)
        Text("14").titleFace(.footnote, bold: false)
        Text("Scaled body").textRole(.body).sharedTextScale(1.5)
        Text("Compact body").textRole(.body).sharedTextDensity(.compact)
        Text("$1,234").textRole(.figureHero)
    }
    .foregroundStyle(ThemeColor.text)
    .padding(Space.l)
    .sharedTheme(.almanac)
}
