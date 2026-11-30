import SwiftUI

/// Grouped content outside a `List`: card fill, `Space.l` padding, `Radius.card` continuous corners.
/// Inside a `List`, don't wrap rows in a Card; give the rows `.listRowBackground(ThemeColor.card.view)`.
public struct Card<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View { content.cardSurface() }
}

public extension View {
    /// Draws this view as a card. Fills inside it use `Radius.nested(in: Radius.card, padding: Space.l)`.
    func cardSurface() -> some View {
        padding(Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ThemeColor.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
        Card { Text("A second card").foregroundStyle(ThemeColor.text) }
    }
    .padding(Space.l)
    .frame(maxHeight: .infinity, alignment: .top)
    .sharedTheme(.midnightSun)
}
