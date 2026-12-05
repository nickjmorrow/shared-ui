import SwiftUI

public extension View {
    /// The state of a row you edit in place, such as an outliner's block: hovered, it sits on the field color with
    /// `Radius.small` corners; being edited, it also takes a 1 pt accent outline and a 3 pt ring of the accent at 16%
    /// outside it (Grimoire's Quiet Studio). Neither changes the row's size: the ring draws outside its frame, so give
    /// the list at least `Space.xs` between rows. Pad the content yourself (`Space.xs` by `Space.s` in Grimoire).
    func editHighlight(isEditing: Bool, isHovered: Bool = false) -> some View {
        modifier(EditHighlight(isEditing: isEditing, isHovered: isHovered))
    }
}

struct EditHighlight: ViewModifier {
    let isEditing: Bool
    let isHovered: Bool
    static let ringWidth: CGFloat = 3

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
        content
            .background { if isEditing || isHovered { shape.fill(ThemeColor.field) } }
            .overlay {
                if isEditing {
                    Group {
                    shape.strokeBorder(ThemeColor.accent, lineWidth: 1)
                    shape.inset(by: -Self.ringWidth / 2)
                        .stroke(ThemeColor.accent.soft(.chip), lineWidth: Self.ringWidth)
                        .accessibilityHidden(true)
                    }
                    .allowsHitTesting(false)
                }
            }
            .animation(Motion.press, value: isEditing)
            .animation(Motion.press, value: isHovered)
    }
}

#Preview("Edit highlight") {
    VStack(alignment: .leading, spacing: Space.s) {
        Text("A block at rest").padding(.vertical, Space.xs).padding(.horizontal, Space.s)
        Text("A hovered block").padding(.vertical, Space.xs).padding(.horizontal, Space.s).editHighlight(isEditing: false, isHovered: true)
        Text("[[A block]] being edited").font(.system(.callout, design: .monospaced))
            .padding(.vertical, Space.xs).padding(.horizontal, Space.s).editHighlight(isEditing: true)
    }
    .padding(Space.xl)
    .cardSurface(.roomy)
    .padding(Space.l)
    .sharedTheme(.grimoire)
}
