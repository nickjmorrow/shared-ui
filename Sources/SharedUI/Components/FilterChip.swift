import SwiftUI

/// A chip you tap to turn a filter or choice on and off: "Unread", "Chest", "Produce 4". It is a button, it says
/// whether it is selected to VoiceOver, and at accessibility text sizes its title wraps instead of truncating.
/// Put a row of them in a sideways `ScrollView`. `Chip` is the one that only shows a status.
public struct FilterChip: View {
    public enum Look: Sendable, CaseIterable {
        /// On is an accent fill with an `onAccent` label: a filter bar's current choice.
        case solid
        /// On is an accent tint with an accent label: one of several things that are on, or a search term.
        case soft
        /// On is the soft look with an accent outline; off is a thin outline with no fill: a row of things shown
        /// and hidden, where an off chip should recede.
        case outlined
    }

    public enum Outline: Sendable, CaseIterable {
        case capsule
        /// `Radius.control` corners, for chips beside square controls.
        case rounded
    }

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.controlSize) private var controlSize
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.controlLook) private var controlLook
    let title: String
    let systemImage: String?
    let trailingSystemImage: String?
    let detail: String?
    let isOn: Bool
    let look: Look
    let outline: Outline?
    let strikesWhenOff: Bool
    let action: @MainActor () -> Void
    private var longPress: (label: String, action: @MainActor () -> Void)?
    private var tintName: String?

    /// `detail` is a count or amount after the title. `trailingSystemImage` is a symbol at the end: "xmark" on a
    /// search term a tap removes, "chevron.down" on a chip that opens a menu. `strikesWhenOff` strikes the title
    /// through and dims it when off, for a chip that hides things.
    public init(_ title: String, systemImage: String? = nil, trailingSystemImage: String? = nil, detail: String? = nil,
                isOn: Bool, look: Look = .solid, outline: Outline? = nil, strikesWhenOff: Bool = false,
                action: @escaping @MainActor () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.trailingSystemImage = trailingSystemImage
        self.detail = detail
        self.isOn = isOn
        self.look = look
        self.outline = outline
        self.strikesWhenOff = strikesWhenOff
        self.action = action
    }

    /// Adds a second action on a long press (iPhone and iPad), offered to VoiceOver and other platforms as an action
    /// named `label` ("Show only these"). The tap still runs the chip's own action, and never after a long press.
    public func onLongPress(_ label: String, perform action: @escaping @MainActor () -> Void) -> FilterChip {
        var chip = self
        chip.longPress = (label, action)
        return chip
    }

    /// Draws the chip in one of the theme's extras instead of the accent, so a row of filters can be colored by
    /// group (Sprig's topics): off is the extra's soft tint with its label in the extra, on is the extra's solid fill
    /// with a black or white label, whichever reads better (`filledInk`). The color shows while off, so the look
    /// matters only for `.outlined`, whose off chip stays a clear outline. Labels are nudged toward the text color
    /// where the extra would read under 4.5:1 on its tint, as the soft look's are.
    public func tint(_ extra: String) -> FilterChip {
        var chip = self
        chip.tintName = extra
        return chip
    }

    /// The label on a tinted chip that is on: the swatch's background or text color, whichever has more contrast on
    /// the extra.
    public static func filledInk(on fill: RGB, in swatch: Swatch) -> RGB {
        fill.contrast(with: swatch.background) >= fill.contrast(with: swatch.text) ? swatch.background : swatch.text
    }

    /// The chip's drawn height on iPhone. Internal so the design reference can state it.
    static let phoneHeight: CGFloat = 32

    /// How tall the chip draws: 32 pt, or 28 and 22 on the Mac at the regular and small control sizes.
    public static func height(_ controlSize: ControlSize) -> CGFloat {
        #if os(macOS)
        ButtonMetrics.isSmall(controlSize) ? 22 : 28
        #else
        phoneHeight
        #endif
    }

    /// A control's least height in a row of a `Form` or `List` (`.rowsInList()`): none, since the row is the target and
    /// a 44 pt control would make the row taller than the form's own. Elsewhere, `hitHeight(_:)`.
    static func hitHeight(_ controlSize: ControlSize, inList: Bool) -> CGFloat? {
        inList ? nil : hitHeight(controlSize)
    }

    /// How tall the tap area is: Apple's 44 pt where fingers tap, the drawn height on the Mac. The chip takes this
    /// much room in a layout, so on iPhone a bar of chips is 44 pt tall with 6 pt of clear space above and below
    /// the drawn 32: take that off the bar's own vertical padding.
    public static func hitHeight(_ controlSize: ControlSize) -> CGFloat {
        #if os(macOS)
        height(controlSize)
        #else
        Target.minimum
        #endif
    }

    /// The role of the label for a state. The fill is the field color when off, the accent or its tint when on.
    public static func ink(isOn: Bool, look: Look, strikesWhenOff: Bool = false) -> ColorRole {
        guard isOn else { return strikesWhenOff ? .dim : .text }
        return look == .solid ? .onAccent : .accent
    }

    /// The tint extra's color in this appearance, when the chip has one the theme defines.
    private var tintColor: RGB? {
        guard let tintName else { return nil }
        return theme.extra(tintName, for: scheme)
    }

    private var fill: AnyShapeStyle {
        if let tint = tintColor, isEnabled {
            return AnyShapeStyle(isOn ? tint.color : tint.color.opacity(SoftTint.chip.opacity))
        }
        guard isOn, isEnabled else { return AnyShapeStyle(ThemeColor.field) }
        return look == .solid ? AnyShapeStyle(ThemeColor.accent) : AnyShapeStyle(ThemeColor.accent.soft(.mark))
    }

    /// The label's color. An on soft or outlined chip's accent label sits on the accent's own tint, so it is nudged
    /// toward the text color where it would read under 4.5:1 there (`Swatch.softInk`).
    private var labelStyle: AnyShapeStyle {
        guard isEnabled else { return AnyShapeStyle(ThemeColor.faint) }
        if let tint = tintColor, !(look == .outlined && !isOn) {
            let swatch = theme.swatch(for: scheme)
            return AnyShapeStyle((isOn ? Self.filledInk(on: tint, in: swatch)
                                       : swatch.softInk(tint, tint: .chip, over: [.background, .bar, .card, .field])).color)
        }
        let role = Self.ink(isOn: isOn, look: look, strikesWhenOff: strikesWhenOff)
        guard isOn, look != .solid else { return AnyShapeStyle(ThemeColor(role)) }
        let swatch = theme.swatch(for: scheme)
        return AnyShapeStyle(swatch.softInk(swatch.accent, tint: .mark, over: [.background, .bar, .card, .field]).color)
    }

    private var isClear: Bool { look == .outlined && !(isOn && isEnabled) }
    private var border: AnyShapeStyle {
        guard isOn, isEnabled else { return AnyShapeStyle(ThemeColor.line) }
        return tintColor.map { AnyShapeStyle($0.color) } ?? AnyShapeStyle(ThemeColor.accent)
    }

    /// The outline: the one asked for, else the theme's control shape (`ControlLook.shape`).
    private var shape: AnyShape {
        // A wrapped title in a capsule loses its corners, so big text gets a rounded rectangle.
        if typeSize.isAccessibilitySize { return AnyShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous)) }
        switch outline {
        case .capsule: return AnyShape(Capsule(style: .circular))
        case .rounded: return AnyShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        case nil: return AnyShape(ControlShape(controlLook.shape))
        }
    }

    /// The drawn height: the theme's control height, or the small size's.
    private var drawnHeight: CGFloat { ButtonMetrics.isSmall(controlSize) ? Self.height(controlSize) : controlLook.height }

    /// The label's content at one weight.
    private func content(_ weight: Font.Weight) -> some View {
        HStack(spacing: Space.xs) {
            if let systemImage { Image(systemName: systemImage).imageScale(.small) }
            Text(title)
                .strikethrough(strikesWhenOff && !isOn)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                .multilineTextAlignment(.leading)
            if let detail { Text(detail).monospacedDigit().opacity(0.75) }
            if let trailingSystemImage { Image(systemName: trailingSystemImage).imageScale(.small).fontWeight(.semibold) }
        }
        .modifier(RoleFont(style: .subheadline, weight: weight))
    }

    private var label: some View {
        // An on chip's label is semibold. A hidden semibold copy holds the chip at that size in both states, so
        // selecting never makes it wider and a wrapping bar doesn't reflow the chips after it.
        content(.semibold)
            .hidden()
            .accessibilityHidden(true)
            .overlay { content(isOn ? .semibold : .regular) }
            .foregroundStyle(labelStyle)
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.xs)
        .frame(minHeight: drawnHeight)
        .background(isClear ? AnyShapeStyle(.clear) : fill, in: shape)
        .overlay { if look == .outlined { shape.stroke(border, lineWidth: 1) } }
        .frame(minHeight: Self.hitHeight(controlSize))
    }

    public var body: some View {
        #if os(iOS)
        if let longPress {
            // A button would also run its tap when a long press ends, so the two gestures are taken by hand and
            // the chip tells VoiceOver it is a button itself.
            label
                .contentShape(Rectangle())
                .onTapGesture { if isEnabled { action() } }
                .onLongPressGesture { if isEnabled { longPress.action() } }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { action() }
                .accessibilityAction(named: longPress.label) { longPress.action() }
        } else {
            button
        }
        #else
        if let longPress {
            button.accessibilityAction(named: longPress.label) { longPress.action() }
        } else {
            button
        }
        #endif
    }

    private var button: some View {
        Button(action: action) { label }
            .buttonStyle(.pressable)
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

#Preview("Filter chips") {
    @Previewable @State var on: Set = ["Unread", "Produce"]
    func flip(_ name: String) { on.formSymmetricDifference([name]) }
    return VStack(alignment: .leading, spacing: Space.s) {
        HStack {
            ForEach(["All", "Unread", "Starred"], id: \.self) { name in
                FilterChip(name, systemImage: name == "Starred" ? "star.fill" : nil, isOn: on.contains(name)) { flip(name) }
            }
        }
        HStack {
            FilterChip("Produce", detail: "4", isOn: on.contains("Produce"), look: .soft, strikesWhenOff: true) { flip("Produce") }
            FilterChip("Dairy", detail: "2", isOn: on.contains("Dairy"), look: .soft, strikesWhenOff: true) { flip("Dairy") }
            FilterChip("from: nyt", trailingSystemImage: "xmark", isOn: true, look: .soft) {}
        }
        HStack {
            FilterChip("Rounded", isOn: true, outline: .rounded) {}
            FilterChip("Off", isOn: false, outline: .rounded) {}
            FilterChip("Disabled", isOn: true) {}.disabled(true)
        }
        HStack {
            ForEach([("AI", "topicTech"), ("Science", "topicIdeas"), ("Money", "topicLife"), ("Art and craft", "topicMaking"),
                     ("Other", "topicOther")], id: \.0) { name, group in
                FilterChip(name, isOn: on.contains(name)) { flip(name) }.tint(group)
            }
        }
        HStack {
            FilterChip("Shown", detail: "3", isOn: true, look: .outlined) {}
            FilterChip("Hidden", detail: "1", isOn: false, look: .outlined, strikesWhenOff: true) {}
                .onLongPress("Show only these") {}
        }
    }
    .padding(Space.l)
    .sharedTheme(.sprig)
}
