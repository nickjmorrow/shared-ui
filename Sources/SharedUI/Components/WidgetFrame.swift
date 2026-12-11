import SwiftUI
#if canImport(WidgetKit)
    import WidgetKit
#endif

// One family for every home-screen widget: the engraved plate (device-layout's docs/WIDGET-STYLE.md), with the app's
// element shown as Layout shows it. The plate's ground follows the element, a brass hairline frame with four dots sits
// 7 pt in, and the title row is the element mark (the app's plate icon in a ring of the element's colour, with the
// element's sign) beside the brass eyebrow. Everything inside is a drawing at fixed sizes: no text roles, no
// ThemeColor roles (those are for app screens).

/// The four elements of the plate icons. Each app's icon is a plate tinted by one; its widgets carry the same one.
public enum PlateElement: String, CaseIterable, Sendable {
    case fire, earth, air, water

    /// The widget's ground: the tile of the element's plate icons.
    public var ground: RGB { SharedTheme.plateValues(self).ground }
    /// The element's own colour: the mark's ring and sign.
    public var ink: RGB { SharedTheme.plateValues(self).ink }
    /// The element's sign, after the plates' top markers: fire's triangle, earth's diamond, air's star, water's moon.
    public var symbol: String {
        switch self {
        case .fire: "triangle.fill"
        case .earth: "diamond.fill"
        case .air: "sparkle"
        case .water: "moon.fill"
        }
    }
}

/// The plate's colours beside the element's own: line work, text and notes, the same on every element.
public enum PlateInk {
    public static var brass: Color { SharedTheme.plateBrass.color }
    public static var bone: Color { SharedTheme.plateBone.color }
    public static var muted: Color { SharedTheme.plateMutedValue.color }
}

/// The iPhone's widget families as the plate draws them (full bleed: the widget turns off the system's margins).
public enum WidgetPlateSize: String, CaseIterable, Sendable {
    case small, medium, large

    /// Points on a 393 pt wide iPhone (15 Pro, 16).
    public var size: CGSize {
        switch self {
        case .small: CGSize(width: 158, height: 158)
        case .medium: CGSize(width: 338, height: 158)
        case .large: CGSize(width: 338, height: 354)
        }
    }

    /// The content inset inside the frame. The top is less than a plain plate's 22, since the mark is taller than an
    /// eyebrow: its ring starts 5 pt inside the frame's hairline.
    public var insets: EdgeInsets {
        self == .small ? EdgeInsets(top: 12, leading: 13, bottom: 16, trailing: 14)
            : EdgeInsets(top: 12, leading: 16, bottom: 18, trailing: 20)
    }
}

/// A widget's element, as Layout marks it: the app's plate icon in a ring of the element's colour, the element's
/// sign on a badge at its bottom trailing corner. In the tinted and clear home-screen modes the ring and sign take
/// the system's tint and the icon is desaturated.
public struct ElementMark: View {
    let element: PlateElement
    let icon: Image
    let side: CGFloat
    #if canImport(WidgetKit)
        @Environment(\.widgetRenderingMode) private var mode
    #endif

    /// The ring's outer edge with Layout's mark at the iPhone's 60 pt icon cell: a 37 pt icon (0.62 of the cell), 3 pt
    /// of room and a 3 pt ring drawn on that edge.
    public static let widgetSide: CGFloat = 46

    public init(_ element: PlateElement, icon: Image, side: CGFloat = ElementMark.widgetSide) {
        self.element = element
        self.icon = icon
        self.side = side
    }

    public var body: some View {
        let m = Self.metrics(side)
        ZStack(alignment: .bottomTrailing) {
            plateIcon
                .frame(width: m.icon, height: m.icon)
                .clipShape(.rect(cornerRadius: m.iconRadius, style: .continuous))
                .frame(width: side, height: side)
                .overlay {
                    RoundedRectangle(cornerRadius: m.ringRadius, style: .continuous)
                        .strokeBorder(ink, lineWidth: m.ring)
                        .accentable()
                }
            Image(systemName: element.symbol)
                .font(.drawing(size: m.sign, weight: .semibold))
                .foregroundStyle(ink)
                .accentable()
                .frame(width: m.badge, height: m.badge)
                .background(badgeGround, in: .circle)
                .offset(x: m.badgeOffset, y: m.badgeOffset)
        }
        .frame(width: side, height: side)
        // The eyebrow and the system's widget name say whose widget it is; an element name alone says nothing.
        .accessibilityHidden(true)
    }

    var plateIcon: some View {
        #if canImport(WidgetKit)
            icon.resizable().widgetAccentedRenderingMode(.accentedDesaturated).scaledToFill()
        #else
            icon.resizable().scaledToFill()
        #endif
    }

    var fullColor: Bool {
        #if canImport(WidgetKit)
            mode == .fullColor
        #else
            true
        #endif
    }

    var ink: Color { fullColor ? element.ink.color : PlateInk.bone }
    var badgeGround: Color { fullColor ? element.ground.color : .clear }

    /// The mark's parts in proportion to its side, from Layout's mark (46 pt outside the ring): a 3 pt ring, 1.5 pt
    /// of gap, a 37 pt icon, and the sign at 0.32 of the icon on a badge that hangs 6 pt past the corner.
    static func metrics(_ side: CGFloat) -> (ring: CGFloat, icon: CGFloat, ringRadius: CGFloat, iconRadius: CGFloat,
                                             sign: CGFloat, badge: CGFloat, badgeOffset: CGFloat) {
        let k = side / 46, ring = max(2, (3 * k).rounded()), gap = max(1, 1.5 * k)
        let icon = side - 2 * (ring + gap), sign = (icon * 0.32).rounded()
        return (ring, icon, icon * 0.3, icon * 0.24, sign, sign + (6 * k).rounded(), (6 * k).rounded())
    }
}

/// The plate's frame: a 0.6 pt brass hairline 7 pt in at 55%, with a 2.6 pt dot on each side 23 pt from the top and
/// from the bottom. Hidden from VoiceOver.
struct WidgetEdge: View {
    static let inset: CGFloat = 7
    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: Radius.widgetInset, style: .continuous).inset(by: Self.inset)
                    .stroke(PlateInk.brass, lineWidth: 0.6).opacity(0.55)
                Path { path in
                    for x in [Self.inset, geo.size.width - Self.inset] {
                        for y in [23, geo.size.height - 23] {
                            path.addEllipse(in: CGRect(x: x - 1.3, y: y - 1.3, width: 2.6, height: 2.6))
                        }
                    }
                }
                .fill(PlateInk.brass)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The small capitals at the top of a plate: 8.5 pt, tracking 1.8, brass.
public struct WidgetEyebrow: View {
    let text: String
    public init(_ text: String) { self.text = text }
    public var body: some View {
        Text(text).font(.drawing(size: 8.5)).tracking(1.8).textCase(.uppercase).foregroundStyle(PlateInk.brass)
            .lineLimit(2).lineSpacing(1).fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A home-screen widget on its element's plate. Put it at the root of the widget's view, and give the configuration
/// `.contentMarginsDisabled()`: the plate sets its own insets.
///
///     WidgetFrame("Today", element: .earth, icon: Image("Plate"), size: .small) { TodayRows(entry) }
///
/// `icon` is the app's plate as an image asset in the widget target (an app icon can't be read as an image). The
/// ground is the widget's `containerBackground`, so in the tinted and clear home-screen modes the system removes it
/// and the frame with it. Light and dark look the same: the plate is dark, like the icons.
public struct WidgetFrame<Content: View>: View {
    let title: String?
    let element: PlateElement
    let icon: Image
    let size: WidgetPlateSize
    let content: Content

    /// The mark and the eyebrow in a row over the content: most widgets.
    public init(_ title: String, element: PlateElement, icon: Image, size: WidgetPlateSize,
                @ViewBuilder content: () -> Content) {
        self.title = title
        self.element = element
        self.icon = icon
        self.size = size
        self.content = content()
    }

    /// The mark alone in a column at the leading edge, the content beside it at full height: a medium widget whose
    /// content has headings of its own (columns, a card and its reading).
    public init(element: PlateElement, icon: Image, size: WidgetPlateSize, @ViewBuilder content: () -> Content) {
        title = nil
        self.element = element
        self.icon = icon
        self.size = size
        self.content = content()
    }

    public var body: some View {
        Group {
            if let title {
                VStack(alignment: .leading, spacing: Space.s) {
                    HStack(spacing: Space.s) {
                        ElementMark(element, icon: icon)
                        WidgetEyebrow(title)
                        Spacer(minLength: 0)
                    }
                    content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            } else {
                HStack(alignment: .top, spacing: Space.m) {
                    ElementMark(element, icon: icon)
                    content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .padding(size.insets)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.colorScheme, .dark)
        .widgetGround(element)
    }
}

extension View {
    /// The plate behind a widget, as the widget's container background so the system can take it away.
    func widgetGround(_ element: PlateElement) -> some View {
        #if canImport(WidgetKit)
            containerBackground(for: .widget) { PlateGround(element: element) }
        #else
            background { PlateGround(element: element) }
        #endif
    }

    func accentable() -> some View {
        #if canImport(WidgetKit)
            widgetAccentable()
        #else
            self
        #endif
    }
}

/// The element's ground with the plate's frame on it.
struct PlateGround: View {
    let element: PlateElement
    var body: some View { element.ground.color.overlay { WidgetEdge() } }
}

/// A widget as the home screen shows it, outside WidgetKit (previews, catalogs, Layout, tests): the ground and the
/// system's corner at the family's real size.
public struct WidgetPreview<Content: View>: View {
    let size: WidgetPlateSize
    let element: PlateElement
    let content: Content

    public init(_ size: WidgetPlateSize, element: PlateElement, @ViewBuilder content: () -> Content) {
        self.size = size
        self.element = element
        self.content = content()
    }

    public var body: some View {
        content
            .frame(width: size.size.width, height: size.size.height)
            .background { PlateGround(element: element) }
            .clipShape(.rect(cornerRadius: Radius.widget, style: .continuous))
    }
}

// No `.sharedTheme` here: a widget never takes one (it would paint the app screen's ground); the frame draws its own.
#Preview("Widget frames") {
    let icon = Image(systemName: "seal.fill")
    VStack(spacing: Space.l) {
        ForEach(PlateElement.allCases, id: \.self) { element in
            HStack(spacing: Space.l) {
                WidgetPreview(.small, element: element) {
                    WidgetFrame("Up next", element: element, icon: icon, size: .small) {
                        Text("Field notes on moss").font(.drawing(size: 12.5, weight: .semibold, design: .serif))
                            .foregroundStyle(PlateInk.bone)
                    }
                }
                WidgetPreview(.medium, element: element) {
                    WidgetFrame("Reading", element: element, icon: icon, size: .medium) {
                        Text("The Glass Orchard").font(.drawing(size: 12.5, weight: .semibold, design: .serif))
                            .foregroundStyle(PlateInk.bone)
                    }
                }
            }
        }
    }
    .padding()
}
