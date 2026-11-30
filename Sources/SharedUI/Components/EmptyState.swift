import SwiftUI

/// What a screen or list shows when it has nothing yet. Say what's missing and how to get some, in a sentence.
/// Built on `ContentUnavailableView`, so it centers itself and reads well with VoiceOver.
public struct EmptyState<Actions: View>: View {
    let title: String
    let systemImage: String
    let message: String?
    let actions: Actions

    public init(_ title: String, systemImage: String, message: String? = nil, @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actions = actions()
    }

    public var body: some View {
        ContentUnavailableView {
            Label { Text(title).foregroundStyle(ThemeColor.text) } icon: { Image(systemName: systemImage).foregroundStyle(ThemeColor.dim) }
        } description: {
            if let message { Text(message).foregroundStyle(ThemeColor.dim) }
        } actions: {
            actions
        }
    }
}

public extension EmptyState where Actions == EmptyView {
    init(_ title: String, systemImage: String, message: String? = nil) {
        self.init(title, systemImage: systemImage, message: message) { EmptyView() }
    }
}

#Preview("Empty state") {
    EmptyState("No workouts yet", systemImage: "figure.strengthtraining.traditional",
               message: "Finished workouts show up here.") {
        Button("Start a workout") {}.buttonStyle(.primary(compact: true))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .sharedTheme(.forge)
}
