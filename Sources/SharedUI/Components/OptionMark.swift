import SwiftUI

/// What sits before an option's name, and before the chosen value: a symbol (a status glyph), a symbol in a color
/// (a priority in its tint), or a colored dot alone (a label's color). Dropdowns, picker rows, option lists and menu
/// chips draw it from `.optionImage` and `.optionColor`; a style of an app's own can draw it too.
public struct OptionMark: View {
    let image: String?
    let color: Color?

    /// Nothing is drawn when both are nil.
    public init(image: String?, color: Color?) {
        self.image = image
        self.color = color
    }

    /// A dot's width: about a symbol's at small scale.
    public static let swatch: CGFloat = 10

    public var isEmpty: Bool { image == nil && color == nil }

    public var body: some View {
        if let image {
            if let color {
                Image(systemName: image).imageScale(.small).foregroundStyle(color)
            } else {
                Image(systemName: image).imageScale(.small)
            }
        } else if let color {
            Circle()
                .fill(color)
                .overlay { Circle().strokeBorder(ThemeColor.line, lineWidth: 0.5) }
                .frame(width: Self.swatch, height: Self.swatch)
                .accessibilityHidden(true)
        }
    }
}

#if !os(watchOS)
/// A menu item's icon. A system menu draws a symbol in the label color and ignores a color set on it, so a mark with
/// a color is drawn into a bitmap, which the menu shows as it is.
struct MenuMark: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    let image: String?
    let color: Color?

    var body: some View {
        if let color, let bitmap = MenuMark.bitmap(image: image, color: color, scheme: scheme, scale: scale) {
            Image(decorative: bitmap, scale: scale)
        } else if let image {
            Image(systemName: image)
        }
    }

    @MainActor
    static func bitmap(image: String?, color: Color, scheme: ColorScheme, scale: CGFloat) -> CGImage? {
        let renderer = ImageRenderer(content: OptionMark(image: image, color: color)
            .imageScale(.medium)
            .frame(width: 16, height: 16)
            .environment(\.colorScheme, scheme))
        renderer.scale = scale
        return renderer.cgImage
    }
}

/// A menu item: the option's name with its mark when it has one.
struct MenuOptionLabel: View {
    let title: String
    let image: String?
    let color: Color?

    var body: some View {
        if image == nil, color == nil {
            Text(title)
        } else {
            Label { Text(title) } icon: { MenuMark(image: image, color: color) }
        }
    }
}
#endif
