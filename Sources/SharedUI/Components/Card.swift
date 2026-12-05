import SwiftUI

/// Grouped content outside a `List`: card fill, `Space.l` padding, `Radius.card` continuous corners (a glass
/// theme's own corners and see-through fill where its cards are glass).
/// Inside a `List`, don't wrap rows in a Card; give the rows `.listRowBackground(ThemeColor.card.view)`.
public struct Card<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View { content.cardSurface() }
}

/// How tight a card is. `.regular` is what `.cardSurface()` draws.
public enum CardDensity: Sendable, CaseIterable {
    /// `Space.l` padding, `Radius.card` corners: a card on a phone screen.
    case regular
    /// `Space.m` padding, `Radius.control` corners: a card in a Mac list or a dense column.
    case compact
    /// No padding, `Radius.card` corners, content clipped to them: a group of rows that pad themselves and are
    /// separated by hairlines.
    case rows
    /// `Space.xl` padding, `Radius.card` corners: a reading surface that wants room around its text (a journal day,
    /// a page body), on a wide screen.
    case roomy

    public var padding: CGFloat {
        switch self {
        case .roomy: Space.xl
        case .regular: Space.l
        case .compact: Space.m
        case .rows: 0
        }
    }

    public var radius: CGFloat { self == .compact ? Radius.control : Radius.card }

    /// The width of the colored leading edge `.cardSurface(_:edge:)` draws.
    public static let edgeWidth: CGFloat = 3
}

/// The one place a card is drawn: the card color in the density's shape, with the outline and shadow the theme's
/// `cardStyle` asks for in this appearance, and an optional colored leading edge.
private struct CardSurface<Edge: ShapeStyle>: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let density: CardDensity
    let hugsContent: Bool
    let edge: Edge?
    /// `.cardSurface()` has never clipped its content; the densities always have.
    let clips: Bool

    func body(content: Content) -> some View {
        let glass = theme.glass(for: scheme)
        let shape = RoundedRectangle(cornerRadius: glass?.radius(for: density) ?? density.radius, style: .continuous)
        let style = theme.cardStyle(for: scheme)
        let shadow = style.shadow
        // Glass under Reduce Transparency: the opaque card color, outlined in the line color.
        let seeThrough = glass.flatMap { reduceTransparency ? nil : $0 }
        let padded = content
            .padding(density.padding)
            .padding(.leading, edge == nil ? 0 : CardDensity.edgeWidth)
            .frame(maxWidth: hugsContent ? nil : .infinity, alignment: .leading)
        return Group { if clips { padded.clipShape(shape) } else { padded } }
            .background {
                if let seeThrough {
                    shape.fill(seeThrough.tint.color.opacity(seeThrough.fill))
                } else if style != .outlined {
                    shape.fill(ThemeColor.card)
                } else {
                    shape.fill(ThemeColor.card)
                        .shadow(color: theme.swatch(for: scheme).text.color.opacity(shadow.opacity), radius: shadow.radius, y: shadow.y)
                }
            }
            // Decoration only: the overlays never take a tap from the content under them.
            .overlay {
                Group {
                    if let seeThrough {
                        shape.strokeBorder(seeThrough.tint.color.opacity(seeThrough.border), lineWidth: style.borderWidth)
                    } else if style.borderWidth > 0 {
                        shape.strokeBorder(ThemeColor.line, lineWidth: style.borderWidth)
                    }
                }
                .allowsHitTesting(false)
            }
            // Over the outline, so an outlined theme shows the whole edge and not the outline on its outer point.
            .overlay {
                // The fill covers the whole card and the mask only hides it, so without this the card's content
                // takes no taps (0.5.16 and earlier).
                if let edge {
                    shape.fill(edge).mask(alignment: .leading) { Rectangle().frame(width: CardDensity.edgeWidth) }
                        .allowsHitTesting(false)
                }
            }
    }
}

public extension View {
    /// Draws this view as a card at another density: `.cardSurface(.compact)` for a Mac list's cards,
    /// `.cardSurface(.rows)` around a `VStack(spacing: 0)` of rows. `hugsContent: true` keeps the card as wide as
    /// what's in it instead of the full width, for cards side by side in a flow row.
    func cardSurface(_ density: CardDensity, hugsContent: Bool = false) -> some View {
        modifier(CardSurface<ThemeColor>(density: density, hugsContent: hugsContent, edge: nil, clips: true))
    }

    /// Draws this view as a card. Fills inside it use `Radius.nested(in: Radius.card, padding: Space.l)`.
    func cardSurface() -> some View {
        modifier(CardSurface<ThemeColor>(density: .regular, hugsContent: false, edge: nil, clips: false))
    }

    /// A card with a colored leading edge, for a row whose color is data: an event in its calendar's color, an
    /// issue in its label's. The edge is `CardDensity.edgeWidth` wide, follows the card's corners and covers the outline; the content
    /// is padded clear of it. Color alone never carries meaning, so the row still names what the color stands for.
    func cardSurface(_ density: CardDensity = .compact, edge: some ShapeStyle, hugsContent: Bool = false) -> some View {
        modifier(CardSurface(density: density, hugsContent: hugsContent, edge: edge, clips: true))
    }

    /// A block set into a card or a screen on the field color, as wide as its content: a revealed answer, a code
    /// sample, a note inside a card. `Space.m` padding and `Radius.control` corners; `compact: true` is `Space.s`
    /// and `Radius.small`, for a small block in a dense diagram.
    func insetSurface(compact: Bool = false) -> some View {
        padding(compact ? Space.s : Space.m)
            .background(ThemeColor.field, in: RoundedRectangle(cornerRadius: compact ? Radius.small : Radius.control, style: .continuous))
    }
}

#Preview("Card") {
    VStack(spacing: Space.m) {
        Card {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Bench press").textRole(.headline).foregroundStyle(ThemeColor.text)
                Text("3 sets · 8 reps · 60 kg").textRole(.figure).foregroundStyle(ThemeColor.dim)
            }
        }
        Text("Compact, for a Mac list").foregroundStyle(ThemeColor.text).cardSurface(.compact)
        Text("Edged: a row in its calendar's color").foregroundStyle(ThemeColor.text).cardSurface(edge: ThemeColor.info)
        HStack {
            Text("Hugs").foregroundStyle(ThemeColor.text).cardSurface(.compact, hugsContent: true)
            Card { Text("Set in").foregroundStyle(ThemeColor.text).insetSurface() }
        }
        VStack(spacing: 0) {
            Text("First row").padding(Space.m).frame(maxWidth: .infinity, alignment: .leading)
            Rectangle().fill(ThemeColor.line).frame(height: 1)
            Text("Second row").padding(Space.m).frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(ThemeColor.text)
        .cardSurface(.rows)
    }
    .padding(Space.l)
    .frame(maxHeight: .infinity, alignment: .top)
    .sharedTheme(.midnightSun)
}

#Preview("Outlined cards (Almanac, light)") {
    VStack(spacing: Space.m) {
        Card { Text("Dinner with Maya").textRole(.title).foregroundStyle(ThemeColor.text) }
        Text("Morning run").foregroundStyle(ThemeColor.text).cardSurface(edge: ThemeColor.warning)
    }
    .padding(Space.l)
    .frame(maxHeight: .infinity, alignment: .top)
    .sharedTheme(.almanac)
    .environment(\.colorScheme, .light)
}
