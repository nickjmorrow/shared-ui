// Nothing here may be flagged by lint/consumer.swiftlint.yml.
import SharedUI
import SwiftUI

struct Clean: View {
    @State private var count = 0
    var body: some View {
        VStack(spacing: Space.s) {
            Text("Title").textRole(.title).foregroundStyle(ThemeColor.text)
            Text("Body").font(.body).foregroundStyle(ThemeColor.dim)
            Text("Serif").font(.custom("Literata", size: 22, relativeTo: .title2))
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(ThemeColor.card)
            Text("Color(red: in a string is fine").foregroundStyle(Color.primary)
            Text("Extra").foregroundStyle(ThemeExtra("coral"))
            Text("Clipped").clipShape(.rect(cornerRadius: Radius.card, style: .continuous))
            NavigationStack { Text(".foregroundColor( and NavigationView in a string are fine") }
            TabView { Tab("Home", systemImage: "house") { Text("Home") } }
            Text("Two").onChange(of: count) { old, new in print(old, new) }
            Text("None").onChange(of: count) { print("changed") }
            Text("Sleep").task { try? await Task.sleep(for: .seconds(1)) }
            // .cornerRadius( and .tabItem in a comment are fine
        }
    }
}
