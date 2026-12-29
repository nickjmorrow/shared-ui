import SwiftUI

public extension SharedTheme {
    /// How a theme with `cardStyle: .glass` draws its cards, stat tiles and primary buttons: Forge's Studio Glass.
    /// A card is a pale tint at a low opacity over the screen's ground, edged with a hairline of the same tint, with
    /// larger corners; under Reduce Transparency it is the opaque card color with a 1 pt line outline instead.
    ///
    /// No backdrop blur: what lies behind a card is the screen's ground (a gradient and a soft glow), which blur
    /// leaves unchanged, and a material would add a gray of its own that the contrast tests can't see. The swatch's
    /// `card` and `field` stay the opaque equivalents over `background`, and `GlassTests` checks every pair a card
    /// carries over the brightest ground a card can sit on.
    struct Glass: Sendable, Hashable, Codable {
        /// The tint of the fills and hairlines: Forge's cream.
        public var tint: RGB
        /// The card's fill: the tint at this opacity.
        public var fill: Double
        /// The field role's fill (inputs, secondary buttons, inset surfaces, the pill's track) and a `StatTile`'s:
        /// the tint at this opacity, so it sits above the card as an opaque field does.
        public var tileFill: Double
        /// The hairline around a card and a tile: the tint at this opacity.
        public var border: Double
        /// A regular card's corners, and a `.rows` card's.
        public var radius: CGFloat
        /// A compact card's corners, and a `StatTile`'s.
        public var compactRadius: CGFloat
        /// The accent glow under an enabled primary button: the accent at this opacity, `buttonGlowRadius` blur,
        /// `buttonGlowY` down. Zero draws none.
        public var buttonGlow: Double
        public var buttonGlowRadius: CGFloat
        public var buttonGlowY: CGFloat
        /// The glow under a compact primary button (a row's Start), as a fraction of `buttonGlow`: 1 is the same glow,
        /// lower is softer where several sit stacked in a list.
        public var compactGlowScale: Double

        public init(tint: RGB, fill: Double, tileFill: Double, border: Double, radius: CGFloat = Radius.widget,
                    compactRadius: CGFloat = Radius.widgetInset, buttonGlow: Double = 0, buttonGlowRadius: CGFloat = 9,
                    buttonGlowY: CGFloat = 6, compactGlowScale: Double = 1) {
            self.tint = tint
            self.fill = fill
            self.tileFill = tileFill
            self.border = border
            self.radius = radius
            self.compactRadius = compactRadius
            self.buttonGlow = buttonGlow
            self.buttonGlowRadius = buttonGlowRadius
            self.buttonGlowY = buttonGlowY
            self.compactGlowScale = compactGlowScale
        }

        /// The corners of a card at a density.
        public func radius(for density: CardDensity) -> CGFloat { density == .compact ? compactRadius : radius }

        /// What a glass card's fill comes to over a ground.
        public func card(over ground: RGB) -> RGB { tint.blended(over: ground, opacity: fill) }
        /// What a field or a `StatTile`'s fill comes to inside a glass card over a ground.
        public func tile(over ground: RGB) -> RGB { tint.blended(over: card(over: ground), opacity: tileFill) }
    }

    /// A screen ground in place of the flat background color: a vertical gradient with a soft glow of the accent near
    /// one corner. Drawn by `.sharedTheme(_:)`, `.listSurface()` and `.screenSurface()` in dark mode (and always in a
    /// dark-only theme); the swatch's `background` stays the value for everything that needs one color (a sheet's
    /// ground, the contrast tests' flat case).
    struct Ambient: Sendable, Hashable, Codable {
        public var top: RGB
        public var bottom: RGB
        /// The accent's opacity at the glow's center.
        public var glow: Double
        /// The glow's center, as a fraction of the screen's width and height from the top leading corner.
        public var glowX: Double
        public var glowY: Double
        /// Where the glow has faded out: a fraction of the distance from its center to the farthest corner (CSS
        /// `radial-gradient(circle at x y, …, transparent reach)`).
        public var reach: Double
        /// The glow's color when it isn't the accent (`"glowColor"` in a look file): winter's Forge glows ice blue
        /// and keeps its orange accent. Nil, as in every theme today, glows in the accent.
        public var glowColor: RGB?

        public init(top: RGB, bottom: RGB, glow: Double, glowX: Double, glowY: Double, reach: Double,
                    glowColor: RGB? = nil) {
            self.top = top
            self.bottom = bottom
            self.glow = glow
            self.glowX = glowX
            self.glowY = glowY
            self.reach = reach
            self.glowColor = glowColor
        }

        /// The brightest point of the ground: the glow's center over the gradient's top. Text on the ground, and on a
        /// glass card, is checked here as well as on `top` and `bottom`.
        public func peak(accent: RGB) -> RGB { glow(accent: accent).blended(over: top, opacity: glow) }

        /// The glow's color: `glowColor`, else the accent.
        public func glow(accent: RGB) -> RGB { glowColor ?? accent }

        /// The glow's end radius in a screen of a size.
        public func endRadius(in size: CGSize) -> CGFloat {
            let x = glowX * size.width, y = glowY * size.height
            let far = [CGPoint(x: 0, y: 0), CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)]
                .map { hypot($0.x - x, $0.y - y) }.max() ?? 0
            return far * reach
        }
    }

    /// Every ground a glass card can sit on in an appearance: the flat background, and where there is an ambient
    /// ground, both ends of its gradient and the glow's center.
    func grounds(for scheme: ColorScheme) -> [RGB] {
        let swatch = swatch(for: scheme)
        guard let ambient = ambient(for: scheme) else { return [swatch.background] }
        return [swatch.background, ambient.top, ambient.bottom, ambient.peak(accent: swatch.accent)]
    }

    /// A role's color as text on the field: the role itself, or in a glass theme the role nudged toward the text
    /// color (in twentieths) until it reads at 4.5:1 on a see-through field inside a card over every ground. What a
    /// secondary button's label is drawn in; `ThemeColor.accent.onField` for other text on a field.
    func fieldInk(_ role: ColorRole, for scheme: ColorScheme) -> RGB {
        let swatch = swatch(for: scheme)
        // Text already reads; faint is for what is disabled, which must not start to read; onAccent sits on the accent.
        guard let glass = glass(for: scheme), ![.text, .faint, .onAccent].contains(role) else { return swatch[role] }
        return grounds(for: scheme).reduce(swatch[role]) { ink, ground in
            ink.readable(on: glass.tile(over: ground), toward: swatch.text)
        }
    }

    /// The glass look in an appearance, or nil where cards are opaque.
    func glass(for scheme: ColorScheme) -> Glass? { cardStyle(for: scheme) == .glass ? glass : nil }

    /// The ambient ground in an appearance, or nil where the screen is the flat background color.
    func ambient(for scheme: ColorScheme) -> Ambient? { scheme == .dark || isDarkOnly ? ambient : nil }
}

/// The screen's ground: the theme's ambient gradient and glow where it has one, else the background color.
struct ScreenGround: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if let ambient = theme.ambient(for: scheme) {
            content.background { AmbientGround(ambient: ambient, accent: theme.swatch(for: scheme).accent).ignoresSafeArea() }
        } else {
            content.background(ThemeColor.background, ignoresSafeAreaEdges: .all)
        }
    }
}

struct AmbientGround: View {
    let ambient: SharedTheme.Ambient
    let accent: RGB

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [ambient.top.color, ambient.bottom.color], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [ambient.glow(accent: accent).color.opacity(ambient.glow),
                                        ambient.glow(accent: accent).color.opacity(0)],
                               center: UnitPoint(x: ambient.glowX, y: ambient.glowY),
                               startRadius: 0, endRadius: ambient.endRadius(in: geo.size))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The accent glow under an enabled primary button in a glass theme.
struct ButtonGlow: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    let isOn: Bool
    var compact = false

    func body(content: Content) -> some View {
        if isOn, let glass = theme.glass(for: scheme), glass.buttonGlow > 0 {
            let scale = compact ? glass.compactGlowScale : 1
            content.shadow(color: theme.swatch(for: scheme).accent.color.opacity(glass.buttonGlow * scale),
                           radius: glass.buttonGlowRadius * (compact ? max(0.5, scale) : 1), y: glass.buttonGlowY * scale)
        } else {
            content
        }
    }
}

/// The ground under a bottom bar: see `View.bottomBarSurface()`.
struct BottomBarGround: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if let ambient = theme.ambient(for: scheme) {
            content.background {
                LinearGradient(stops: [.init(color: ambient.bottom.color.opacity(0), location: 0),
                                       .init(color: ambient.bottom.color, location: 0.45)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea(edges: .bottom)
                    .accessibilityHidden(true)
            }
        } else {
            content.background(ThemeColor.bar, ignoresSafeAreaEdges: .bottom)
        }
    }
}
