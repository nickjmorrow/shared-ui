import SwiftUI

/// Grouped content outside a `List`: card fill, `Space.l` padding, `Radius.card` continuous corners.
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

    public var padding: CGFloat {
        switch self {
        case .regular: Space.l
        case .compact: Space.m
        case .rows: 0
        }
    }

    public var radius: CGFloat { self == .compact ? Radius.control : Radius.card }
}

public extension View {
    /// Draws this view as a card at another density: `.cardSurface(.compact)` for a Mac list's cards,
    /// `.cardSurface(.rows)` around a `VStack(spacing: 0)` of rows. `hugsContent: true` keeps the card as wide as
    /// what's in it instead of the full width, for cards side by side in a flow row.
    func cardSurface(_ density: CardDensity, hugsContent: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: density.radius, style: .continuous)
        return padding(density.padding)
            .frame(maxWidth: hugsContent ? nil : .infinity, alignment: .leading)
            .background(ThemeColor.card, in: shape)
            .clipShape(shape)
    }

    /// Draws this view as a card. Fills inside it use `Radius.nested(in: Radius.card, padding: Space.l)`.
    func cardSurface() -> some View {
        padding(Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ThemeColor.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
