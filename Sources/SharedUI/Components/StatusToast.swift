import SwiftUI

/// A small floating capsule that only says something and clears itself: "Synced", "Saved to Downloads", "Offline:
/// changes will sync later". An optional symbol and the message, no button. It is `UndoToast`'s capsule (the raised
/// color with the light `ThemeOverlay.lift` shadow, text-colored, 44 pt tall) so the two read as one family; when the
/// message offers something to do, use `UndoToast` instead.
///
/// The app decides how long it stays: show and hide it with `.enters(from: .bottom)` and `.animate(Motion.standard,
/// value:)`, and clear it after a few seconds. VoiceOver reads it as one element; post an announcement with the same
/// text when it appears, since VoiceOver doesn't notice a view that appears on its own.
public struct StatusToast: View {
    let message: String
    let systemImage: String?

    public init(_ message: String, systemImage: String? = nil) {
        self.message = message
        self.systemImage = systemImage
    }

    public var body: some View {
        Group {
            if let systemImage {
                Label(message, systemImage: systemImage)
            } else {
                Text(message)
            }
        }
        .textRole(.callout, weight: .semibold)
        .padding(.horizontal, Space.l)
        .frame(minHeight: Target.minimum)
        .foregroundStyle(ThemeColor.text)
        .background(ThemeColor.raised, in: Capsule(style: .continuous))
        .shadow(color: ThemeOverlay.liftColor, radius: Space.s, y: Space.xxs)
        .accessibilityElement(children: .combine)
    }
}

#Preview("StatusToast") {
    HStack(spacing: 0) {
        ForEach([ColorScheme.dark, .light], id: \.self) { scheme in
            VStack(spacing: Space.m) {
                StatusToast("Synced", systemImage: "checkmark.circle")
                StatusToast("Offline: changes will sync later", systemImage: "icloud.slash")
                StatusToast("Saved")
            }
            .padding(Space.xl)
            .sharedTheme(.grimoire)
            .environment(\.colorScheme, scheme)
        }
    }
}
