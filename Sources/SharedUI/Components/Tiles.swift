import SwiftUI

/// One number with its name under it, on a field-colored tile: "12 / Sets", "4,820 kg / Volume". Put two to four
/// in a `StatTileRow`, which shares the width between them. The value is a figure (tabular digits) that shrinks
/// before it truncates.
public struct StatTile: View {
    let value: String
    let label: String

    public init(_ value: String, label: String) {
        self.value = value
        self.label = label
    }

    public var body: some View {
        VStack(spacing: Space.xxs) {
            Text(value).textRole(.figureMedium).foregroundStyle(ThemeColor.text).lineLimit(1).minimumScaleFactor(StatTile.minimumScale)
            Text(label).textRole(.caption).foregroundStyle(ThemeColor.dim).lineLimit(2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.m)
        .padding(.horizontal, Space.s)
        .modifier(StatTileGround())
        .accessibilityElement(children: .combine)
    }

    /// How far the value shrinks to fit before it truncates.
    static let minimumScale: CGFloat = 0.6
}

/// A stat tile's fill: the field color, or in a glass theme the glass tint with its hairline and the compact
/// card corners (opaque field under Reduce Transparency, outlined in the line color).
private struct StatTileGround: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if let glass = theme.glass(for: scheme) {
            let shape = RoundedRectangle(cornerRadius: glass.compactRadius, style: .continuous)
            if reduceTransparency {
                content.background(ThemeColor.field, in: shape).overlay { shape.strokeBorder(ThemeColor.line, lineWidth: 1) }
            } else {
                content.background(glass.tint.color.opacity(glass.tileFill), in: shape)
                    .overlay { shape.strokeBorder(glass.tint.color.opacity(glass.border), lineWidth: 1) }
            }
        } else {
            content.background(ThemeColor.field, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
    }
}

/// A row of `StatTile`s of equal width, `Space.s` apart. At the accessibility text sizes it is a column, so each
/// value keeps the full width. In a grouped `List` row, keep it `Space.m` from the row's bottom edge: closer and the
/// cell's rounded mask clips the outer tiles' bottom corners.
public struct StatTileRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.s)) : AnyLayout(HStackLayout(spacing: Space.s))
        layout { content }
    }
}

/// A row's SF Symbol on a small rounded square tinted with its tone: a record, a routine, a rest day. 30 pt at
/// the default text size, growing with it. Decoration unless given a `label`: the row's text says what it is.
/// `color:` is for a color that is data (a cuisine's, a calendar's), as `Chip(_:color:)` is.
public struct IconTile: View {
    @ScaledMetric(relativeTo: .body) private var side: CGFloat = IconTile.side
    let systemImage: String
    let ink: AnyShapeStyle
    let ground: AnyShapeStyle
    let label: String?

    public init(systemImage: String, tone: Chip.Tone = .accent, label: String? = nil) {
        self.systemImage = systemImage
        ink = AnyShapeStyle(ThemeColor(tone.role))
        ground = AnyShapeStyle(ThemeColor(tone.role).soft(.chip))
        self.label = label
    }

    public init(systemImage: String, color: Color, label: String? = nil) {
        self.systemImage = systemImage
        ink = AnyShapeStyle(color)
        ground = AnyShapeStyle(color.opacity(SoftTint.chip.opacity))
        self.label = label
    }

    public var body: some View {
        Image(systemName: systemImage)
            .textRole(.callout)
            .foregroundStyle(ink)
            .frame(width: side, height: side)
            .background(ground, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .accessibilityHidden(label == nil)
            .accessibilityLabel(label ?? "")
    }

    /// The tile's side at the default text size.
    public static let side: CGFloat = 30
}

#Preview("Tiles") {
    VStack(alignment: .leading, spacing: Space.l) {
        StatTileRow {
            StatTile("12", label: "Sets")
            StatTile("4,820 kg", label: "Volume")
            StatTile("48:10", label: "Time")
        }
        HStack(spacing: Space.m) {
            IconTile(systemImage: "trophy.fill", tone: .record)
            Text("Bench press: 80 kg × 5").foregroundStyle(ThemeColor.text)
            Spacer()
            Button("Start") {}.buttonStyle(.primary(compact: true, capsule: true))
        }
        HStack(spacing: Space.m) {
            IconTile(systemImage: "figure.strengthtraining.traditional")
            IconTile(systemImage: "moon.zzz.fill", tone: .info)
            IconTile(systemImage: "checkmark", tone: .done, label: "Done")
        }
    }
    .padding(Space.l)
    .sharedTheme(.forge)
}
