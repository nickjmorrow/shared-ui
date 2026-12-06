import SwiftUI

public extension View {
    /// Draws a control's ground in the theme's control look: its shape, its height, the resting ground when off and the
    /// active look when on. What the default menu chip, dropdown and sort menu draw; a style of an app's own can call
    /// it to keep the theme's ground and change only what is inside.
    func controlSurface(isActive: Bool, isPressed: Bool = false) -> some View {
        modifier(ControlSurface(isActive: isActive, isPressed: isPressed))
    }
}

/// The ground and ink of a control in a `ControlLook`. Internal so the tests can ask it for the colors it picks.
struct ControlSurface: ViewModifier {
    @Environment(\.controlLook) private var look
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    let isActive: Bool
    var isPressed = false

    /// What the ground is filled with, by state. `nil` is no fill.
    static func fill(isActive: Bool, isPressed: Bool, look: ControlLook) -> ColorRole? {
        if isActive {
            switch look.active {
            case .solid: return .accent
            case .soft, .outlined: return nil // the accent's mark tint, drawn below
            case .underline: return isPressed ? .raised : nil
            }
        }
        if isPressed { return .raised }
        return look.resting == .filled ? .field : nil
    }

    /// The label's role, by state: `onAccent` on a solid fill, the accent on a tint or under a line, else the text.
    static func ink(isActive: Bool, look: ControlLook) -> ColorRole {
        guard isActive else { return .text }
        return look.active == .solid ? .onAccent : .accent
    }

    /// Whether the control draws a 1 pt outline, and in which role.
    static func outline(isActive: Bool, look: ControlLook) -> ColorRole? {
        if isActive { return look.active == .outlined ? .accent : nil }
        return look.resting == .outlined ? .line : nil
    }

    private var shape: ControlShape {
        // A wrapped label in a capsule loses its corners, so accessibility sizes get a rounded rectangle.
        ControlShape(typeSize.isAccessibilitySize && look.shape == .capsule ? .rounded : look.shape)
    }

    private var tinted: Bool { isActive && isEnabled && (look.active == .soft || look.active == .outlined) }

    private var inkStyle: AnyShapeStyle {
        guard isEnabled else { return AnyShapeStyle(ThemeColor.faint) }
        let role = Self.ink(isActive: isActive, look: look)
        guard role == .accent else { return AnyShapeStyle(ThemeColor(role)) }
        // The accent on its own tint (or on any ground) is nudged toward the text color where it reads under 4.5:1.
        let swatch = theme.swatch(for: scheme)
        return AnyShapeStyle(swatch.softInk(swatch.accent, tint: .mark, over: [.background, .bar, .card, .field]).color)
    }

    func body(content: Content) -> some View {
        let active = isActive && isEnabled
        content
            .foregroundStyle(inkStyle)
            .padding(.horizontal, look.density.horizontalPadding)
            .padding(.vertical, Space.xs)
            .frame(minHeight: look.height)
            .background {
                if tinted {
                    shape.fill(ThemeColor.accent.soft(.mark))
                } else if let fill = Self.fill(isActive: active, isPressed: isPressed, look: look) {
                    shape.fill(ThemeColor(fill))
                }
            }
            .overlay {
                if let line = Self.outline(isActive: active, look: look) {
                    shape.strokeBorder(ThemeColor(line), lineWidth: 1)
                }
            }
            .overlay(alignment: .bottom) {
                if active, look.active == .underline {
                    Capsule(style: .circular).fill(ThemeColor.accent).frame(height: 2).padding(.horizontal, look.density.horizontalPadding)
                }
            }
            .contentShape(shape)
    }
}
