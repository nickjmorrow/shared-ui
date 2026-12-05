import SwiftUI

/// A small floating capsule that offers one action over the content: "Back to page 40" after a jump, "Undo delete",
/// "Center page". A symbol and a label as one button, then, given `onDismiss`, a hairline and an X. It is the raised
/// color with the light `ThemeOverlay.lift` shadow, text-colored, and every part is at least 44 pt tall.
///
/// Show and hide it with `.enters(from: .bottom)` and `.animate(Motion.standard, value:)`. The X reads "Dismiss"
/// to VoiceOver unless given `dismissLabel`.
public struct UndoToast: View {
    let title: String
    let systemImage: String
    let dismissLabel: String
    let action: @MainActor () -> Void
    let onDismiss: (@MainActor () -> Void)?

    public init(_ title: String, systemImage: String, dismissLabel: String = "Dismiss",
                action: @escaping @MainActor () -> Void, onDismiss: (@MainActor () -> Void)? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.dismissLabel = dismissLabel
        self.action = action
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 0) {
            Button(action: action) {
                Label(title, systemImage: systemImage)
                    .textRole(.callout, weight: .semibold)
                    .padding(.leading, Space.l)
                    .padding(.trailing, onDismiss == nil ? Space.l : Space.s)
                    .frame(minHeight: Target.minimum)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            if let onDismiss {
                Rectangle().fill(ThemeColor.line).frame(width: 1, height: UndoToast.dividerHeight).accessibilityHidden(true)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .textRole(.caption, weight: .semibold)
                        .frame(width: Target.minimum, height: Target.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(dismissLabel)
            }
        }
        .foregroundStyle(ThemeColor.text)
        .background(ThemeColor.raised, in: Capsule(style: .continuous))
        .shadow(color: ThemeOverlay.liftColor, radius: Space.s, y: Space.xxs)
    }

    /// The hairline between the action and the X.
    public static let dividerHeight: CGFloat = Space.l + Space.xs
}

#Preview("UndoToast") {
    HStack(spacing: 0) {
        ForEach([ColorScheme.dark, .light], id: \.self) { scheme in
            VStack(spacing: Space.m) {
                UndoToast("Back to page 40", systemImage: "arrow.uturn.backward", action: {}, onDismiss: {})
                UndoToast("Undo delete", systemImage: "arrow.uturn.backward", action: {}, onDismiss: {})
                UndoToast("Center page", systemImage: "arrow.left.and.right", action: {})
            }
            .padding(Space.xl)
            .sharedTheme(.stacks)
            .environment(\.colorScheme, scheme)
        }
    }
}
