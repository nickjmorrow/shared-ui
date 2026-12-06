import SwiftUI

/// The one main action on a screen: an accent gradient, `onAccent` label, at least 44 pt tall, full width unless compact.
/// `.buttonStyle(.primary)` or `.buttonStyle(.primary(compact: true))`. Disabled, it is a field-colored fill with a
/// faint label. On the Mac, `.controlSize(.small)` makes it a 28 pt control for toolbars and inspectors.
///
/// `.primary(capsule: true)` is the same full-width button as a 44 pt capsule. In a glass theme an enabled primary
/// button has a soft accent glow under it.
///
/// `.primary(compact: true, capsule: true)` is the pill inside a row ("Start" on each routine): a capsule
/// `ButtonMetrics.pillHeight` tall with a subheadline label, in a tap area that is still 44 pt tall. It is the
/// one case where a screen has several primary buttons: the same action, once per row.
public struct PrimaryButtonStyle: ButtonStyle {
    public var compact: Bool
    public var capsule: Bool
    public init(compact: Bool = false, capsule: Bool = false) {
        self.compact = compact
        self.capsule = capsule
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(configuration: configuration, kind: .primary, fills: !compact, capsule: capsule)
    }
}

/// A secondary action: a field-colored fill with an accent label. Use beside or below a primary button, or alone for
/// actions that aren't the screen's main job. Disabled, its label is faint. `.controlSize(.small)` as for primary.
public struct SecondaryButtonStyle: ButtonStyle {
    public var fills: Bool
    public init(fills: Bool = true) { self.fills = fills }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(configuration: configuration, kind: .secondary, fills: fills)
    }
}

/// The size of a primary or secondary button for a control size. iOS has one size, because a touch target is never
/// under 44 pt; on the Mac `.small` and `.mini` are a 28 pt control.
public enum ButtonMetrics {
    public static func isSmall(_ controlSize: ControlSize) -> Bool {
        #if os(macOS)
        controlSize == .small || controlSize == .mini
        #else
        false
        #endif
    }

    public static func minHeight(_ controlSize: ControlSize) -> CGFloat { isSmall(controlSize) ? 28 : Target.minimum }
    public static func radius(_ controlSize: ControlSize) -> CGFloat { isSmall(controlSize) ? Radius.small : Radius.card }

    /// The drawn height of a capsule primary button (`.primary(compact: true, capsule: true)`): the same as a
    /// `FilterChip`. Its tap area keeps `minHeight(_:)`.
    public static let pillHeight: CGFloat = 32
    public static func drawnHeight(_ controlSize: ControlSize, capsule: Bool) -> CGFloat {
        capsule ? min(pillHeight, minHeight(controlSize)) : minHeight(controlSize)
    }
    /// The drawn height when the button may fill its width: a full-width capsule (`.primary(capsule: true)`) is
    /// a 44 pt capsule, not a pill.
    public static func drawnHeight(_ controlSize: ControlSize, capsule: Bool, fills: Bool) -> CGFloat {
        drawnHeight(controlSize, capsule: capsule && !fills)
    }
}

struct ButtonBody: View {
    enum Kind { case primary, secondary }

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize
    let configuration: ButtonStyleConfiguration
    let kind: Kind
    let fills: Bool
    var capsule = false

    /// The label's role. A secondary `Button(role: .destructive)` reads in the danger color; a primary one keeps
    /// the accent fill, because a screen's main action is never the destructive one.
    static func ink(primary: Bool, destructive: Bool, isEnabled: Bool) -> ColorRole {
        guard isEnabled else { return .faint }
        if primary { return .onAccent }
        return destructive ? .danger : .accent
    }

    /// The label's style: a secondary button's sits on the field, so in a glass theme it reads there.
    static func label(_ role: ColorRole) -> AnyShapeStyle {
        role == .accent || role == .danger ? AnyShapeStyle(FieldInk(role: role)) : AnyShapeStyle(ThemeColor(role))
    }

    /// The role of the 1 pt outline, if the button has one. A destructive secondary button is outlined in the
    /// danger color, so it differs from the button beside it in form as well as hue: in a theme whose accent is
    /// red, the two colors alone are too close to tell apart.
    static func outline(primary: Bool, destructive: Bool, isEnabled: Bool) -> ColorRole? {
        !primary && destructive && isEnabled ? .danger : nil
    }

    var body: some View {
        let small = ButtonMetrics.isSmall(controlSize)
        let shape = RoundedRectangle(cornerRadius: ButtonMetrics.radius(controlSize), style: .continuous)
        let fill = capsule ? AnyShape(Capsule(style: .circular)) : AnyShape(shape)
        PressBody(configuration: configuration) {
            configuration.label
                .modifier(RoleFont(style: kind == .primary && !small && !capsule ? .headline : .subheadline, weight: .semibold))
                .foregroundStyle(Self.label(Self.ink(primary: kind == .primary, destructive: configuration.role == .destructive, isEnabled: isEnabled)))
                .frame(maxWidth: fills ? .infinity : nil, minHeight: ButtonMetrics.drawnHeight(controlSize, capsule: capsule, fills: fills))
                .padding(.horizontal, small ? Space.s : Space.m)
                .background {
                    if kind == .primary, isEnabled {
                        PrimaryFill(pressed: configuration.isPressed, shape: fill).modifier(ButtonGlow(isOn: true, compact: !fills))
                    } else {
                        fill.fill(configuration.isPressed && isEnabled ? ThemeColor.raised : ThemeColor.field)
                    }
                }
                .overlay {
                    if let role = Self.outline(primary: kind == .primary, destructive: configuration.role == .destructive, isEnabled: isEnabled) {
                        if capsule {
                            Capsule(style: .circular).strokeBorder(ThemeColor(role), lineWidth: 1)
                        } else {
                            shape.strokeBorder(ThemeColor(role), lineWidth: 1)
                        }
                    }
                }
                // A capsule is drawn shorter than the tap area it sits in.
                .frame(minHeight: ButtonMetrics.minHeight(controlSize))
        }
    }
}

/// The gradient is drawn from resolved theme colors so light and dark each get their own.
private struct PrimaryFill: View {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    let pressed: Bool
    let shape: AnyShape
    var body: some View {
        let s = theme.swatch(for: scheme)
        shape.fill(LinearGradient(colors: pressed ? [s.pressedAccent.color, s.pressedAccent.color] : [s.accentBright.color, s.accent.color],
                                  startPoint: .top, endPoint: .bottom))
    }
}

/// For chips, cards and rows that draw themselves: adds the press feel and nothing else.
public struct PressableButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration) { configuration.label.opacity(configuration.isPressed ? 0.85 : 1) }
    }
}

/// Shared press behavior: scale to `Motion.pressScale` (none under Reduce Motion), and a whole-shape hit area.
private struct PressBody<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let configuration: ButtonStyleConfiguration
    @ViewBuilder let content: Content
    var body: some View {
        content
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .animation(Motion.press, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// The label of a system `.borderedProminent` button, for an app that keeps system buttons under a system theme:
/// `Button { } label: { Text("Keep").onProminentButton() }.buttonStyle(.borderedProminent)`. It draws the theme's
/// `onAccent`, because the system's white label is too faint on a light dark-mode accent. Where the system drops the
/// accent fill (disabled, or a Mac window that isn't frontmost) the system's own label shows.
private struct ProminentLabel<Label: View>: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.appearsActive) private var appearsActive
    let label: Label

    var body: some View {
        if isEnabled, appearsActive { label.foregroundStyle(ThemeColor.onAccent) } else { label }
    }
}

public extension View {
    /// Call on the label of a `.borderedProminent` button so it reads on the theme's accent. See `ProminentLabel`.
    func onProminentButton() -> some View { ProminentLabel(label: self) }
}

public extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
    static func primary(compact: Bool, capsule: Bool = false) -> PrimaryButtonStyle { PrimaryButtonStyle(compact: compact, capsule: capsule) }
    /// The full-width primary button as a 44 pt capsule.
    static func primary(capsule: Bool) -> PrimaryButtonStyle { PrimaryButtonStyle(compact: false, capsule: capsule) }
}

public extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
    static func secondary(fills: Bool) -> SecondaryButtonStyle { SecondaryButtonStyle(fills: fills) }
}

public extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}

#Preview("Buttons") {
    VStack(spacing: Space.m) {
        Button("Start workout") {}.buttonStyle(.primary)
        Button("Save") {}.buttonStyle(.primary(compact: true))
        Button("Start") {}.buttonStyle(.primary(compact: true, capsule: true))
        Button("Add exercise") {}.buttonStyle(.secondary)
        Button("Finish") {}.buttonStyle(.primary).disabled(true)
        Button("Skip") {}.buttonStyle(.secondary).disabled(true)
        Button("End series", role: .destructive) {}.buttonStyle(.secondary)
        HStack {
            Button("Small") {}.buttonStyle(.primary(compact: true))
            Button("Small") {}.buttonStyle(.secondary(fills: false))
        }
        .controlSize(.small)
        Button {} label: { Chip("Tap me", tone: .accent) }.buttonStyle(.pressable)
        Button {} label: { Text("System button").onProminentButton() }.buttonStyle(.borderedProminent)
    }
    .padding(Space.l)
    .sharedTheme(.forge)
}
