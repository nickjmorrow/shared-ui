import CoreGraphics

/// The spacing scale. Pick the nearest step; never write a number for padding or stack spacing.
public enum Space {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 12
    public static let l: CGFloat = 16      // screen gutters, card padding
    public static let xl: CGFloat = 24     // between sections
    public static let xxl: CGFloat = 32
}

/// Corner radii. Always continuous corners: `RoundedRectangle(cornerRadius: Radius.card, style: .continuous)`.
public enum Radius {
    public static let xxs: CGFloat = 2       // chart bars, progress ticks, the thinnest strokes' ends
    public static let xs: CGFloat = 4        // grid cells, color swatches, checkboxes, thumbnails in a row
    public static let small: CGFloat = 6     // chips with corners, compact fields
    public static let control: CGFloat = 10  // text fields and compact controls
    public static let card: CGFloat = 12     // cards, primary buttons and grouped content
    public static let sheet: CGFloat = 20
    public static let widget: CGFloat = 22       // the system's widget container, when a widget draws its own edge
    public static let widgetInset: CGFloat = 16  // a frame drawn inside the widget container

    /// The radius of something inset `padding` inside a shape with radius `outer`: outer = inner + padding,
    /// so nested corners stay concentric. Never below zero.
    public static func nested(in outer: CGFloat, padding: CGFloat) -> CGFloat { max(0, outer - padding) }
}

/// Hit targets.
public enum Target {
    /// Apple's minimum: anything tappable is at least this tall and wide, even if it draws smaller.
    public static let minimum: CGFloat = 44
}
