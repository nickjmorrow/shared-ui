import SwiftUI

/// Motion: quick and decelerating, never bouncy. With Reduce Motion on, movement becomes a short fade.
public enum Motion {
    /// The durations in seconds, for code that needs the number (a `Task.sleep` that waits out an animation, the
    /// design reference). Views use the animations below.
    public static let pressDuration = 0.15
    public static let standardDuration = 0.28
    public static let settleDuration = 0.4
    public static let reducedDuration = 0.12

    /// Press feedback on buttons: 150 ms.
    public static let press = Animation.snappy(duration: pressDuration)
    /// Toggles, rows appearing, small state changes: 280 ms.
    public static let standard = Animation.snappy(duration: standardDuration)
    /// Larger rearrangements: 400 ms.
    public static let settle = Animation.smooth(duration: settleDuration)
    /// What any animation becomes under Reduce Motion.
    public static let reduced = Animation.easeOut(duration: reducedDuration)

    /// How far a pressed control shrinks. Never below 0.95: smaller reads as a bug.
    public static let pressScale: CGFloat = 0.96

    /// The animation to run, honoring Reduce Motion.
    public static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation { reduceMotion ? reduced : animation }
}

private struct AnimateModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation
    let value: Value
    func body(content: Content) -> some View { content.animation(Motion.resolved(animation, reduceMotion: reduceMotion), value: value) }
}

private struct EnterTransition: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let edge: Edge
    func body(content: Content) -> some View {
        content.transition(reduceMotion
            ? .opacity
            : .asymmetric(insertion: .move(edge: edge).combined(with: .opacity), removal: .opacity.combined(with: .scale(scale: 0.96))))
    }
}

public extension View {
    /// Animates changes of `value` with a Motion token, honoring Reduce Motion. Use this instead of `.animation(_:value:)`.
    func animate<Value: Equatable>(_ animation: Animation = Motion.standard, value: Value) -> some View {
        modifier(AnimateModifier(animation: animation, value: value))
    }

    /// Rows and bars that arrive from an edge and leave with a softer fade. A plain fade under Reduce Motion.
    func enters(from edge: Edge = .bottom) -> some View { modifier(EnterTransition(edge: edge)) }
}
