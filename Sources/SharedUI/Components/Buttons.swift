import SwiftUI

/// The one main action on a screen: an accent gradient, `onAccent` label, at least 44 pt tall, full width unless compact.
/// `.buttonStyle(.primary)` or `.buttonStyle(.primary(compact: true))`.
public struct PrimaryButtonStyle: ButtonStyle {
    public var compact: Bool
    public init(compact: Bool = false) { self.compact = compact }

    public func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration) {
            configuration.label
                .textRole(.headline)
                .foregroundStyle(ThemeColor.onAccent)
                .frame(maxWidth: compact ? nil : .infinity, minHeight: Target.minimum)
                .padding(.horizontal, Space.m)
                .background(PrimaryFill(pressed: configuration.isPressed))
        }
    }
}

/// The gradient is drawn from resolved theme colors so light and dark each get their own.
private struct PrimaryFill: View {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    let pressed: Bool
    var body: some View {
        let s = theme.swatch(for: scheme)
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
            .fill(LinearGradient(colors: pressed ? [s.accent.color, s.accent.color] : [s.accentBright.color, s.accent.color],
                                 startPoint: .top, endPoint: .bottom))
    }
}

/// A secondary action: a field-colored fill with an accent label. Use beside or below a primary button, or alone for
/// actions that aren't the screen's main job.
public struct SecondaryButtonStyle: ButtonStyle {
    public var fills: Bool
    public init(fills: Bool = true) { self.fills = fills }

    public func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration) {
            configuration.label
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ThemeColor.accent)
                .frame(maxWidth: fills ? .infinity : nil, minHeight: Target.minimum)
                .padding(.horizontal, Space.m)
                .background(configuration.isPressed ? ThemeColor.raised : ThemeColor.field,
                            in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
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

public extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
    static func primary(compact: Bool) -> PrimaryButtonStyle { PrimaryButtonStyle(compact: compact) }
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
        Button("Add exercise") {}.buttonStyle(.secondary)
        Button {} label: { Chip("Tap me", tone: .accent) }.buttonStyle(.pressable)
    }
    .padding(Space.l)
    .sharedTheme(.forge)
}
