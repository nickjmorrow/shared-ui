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
    struct Glass: Sendable, Hashable {
        /// The tint of the fills and hairlines: Forge's cream.
        public var tint: RGB
        /// The card's fill: the tint at this opacity.
        public var fill: Double
        /// A `StatTile`'s fill inside a card: the tint at this opacity, so the tile sits above the card as field does.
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

        public init(tint: RGB, fill: Double, tileFill: Double, border: Double, radius: CGFloat = Radius.widget,
                    compactRadius: CGFloat = Radius.widgetInset, buttonGlow: Double = 0, buttonGlowRadius: CGFloat = 9,
                    buttonGlowY: CGFloat = 6) {
            self.tint = tint
            self.fill = fill
            self.tileFill = tileFill
            self.border = border
            self.radius = radius
            self.compactRadius = compactRadius
            self.buttonGlow = buttonGlow
            self.buttonGlowRadius = buttonGlowRadius
            self.buttonGlowY = buttonGlowY
        }

        /// The corners of a card at a density.
        public func radius(for density: CardDensity) -> CGFloat { density == .compact ? compactRadius : radius }

        /// What a glass card's fill comes to over a ground.
        public func card(over ground: RGB) -> RGB { tint.blended(over: ground, opacity: fill) }
        /// What a `StatTile`'s fill comes to inside a glass card over a ground.
        public func tile(over ground: RGB) -> RGB { tint.blended(over: card(over: ground), opacity: tileFill) }
    }

    /// A screen ground in place of the flat background color: a vertical gradient with a soft glow of the accent near
    /// one corner. Drawn by `.sharedTheme(_:)`, `.listSurface()` and `.screenSurface()` in dark mode (and always in a
    /// dark-only theme); the swatch's `background` stays the value for everything that needs one color (a sheet's
    /// ground, the contrast tests' flat case).
    struct Ambient: Sendable, Hashable {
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

        public init(top: RGB, bottom: RGB, glow: Double, glowX: Double, glowY: Double, reach: Double) {
            self.top = top
            self.bottom = bottom
            self.glow = glow
            self.glowX = glowX
            self.glowY = glowY
            self.reach = reach
        }

        /// The brightest point of the ground: the glow's center over the gradient's top. Text on the ground, and on a
        /// glass card, is checked here as well as on `top` and `bottom`.
        public func peak(accent: RGB) -> RGB { accent.blended(over: top, opacity: glow) }

        /// The glow's end radius in a screen of a size.
        public func endRadius(in size: CGSize) -> CGFloat {
            let x = glowX * size.width, y = glowY * size.height
            let far = [CGPoint(x: 0, y: 0), CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)]
                .map { hypot($0.x - x, $0.y - y) }.max() ?? 0
            return far * reach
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
                RadialGradient(colors: [accent.color.opacity(ambient.glow), accent.color.opacity(0)],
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

    func body(content: Content) -> some View {
        if isOn, let glass = theme.glass(for: scheme), glass.buttonGlow > 0 {
            content.shadow(color: theme.swatch(for: scheme).accent.color.opacity(glass.buttonGlow),
                           radius: glass.buttonGlowRadius, y: glass.buttonGlowY)
        } else {
            content
        }
    }
}
