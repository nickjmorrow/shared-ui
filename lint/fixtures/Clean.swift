// Nothing here may be flagged by lint/consumer.swiftlint.yml.
import SharedUI
import SwiftUI

/// A label colour as the data stores it (a server, a user's pick).
let storedLabelColor = "#D97BB0"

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
            Text("Plate").font(.drawing(size: 8.5, weight: .medium, design: .serif))
            Text("Day").titleFace(.footnote, bold: false)
            Chip("Bug", color: RGB(hex: storedLabelColor)?.color ?? SharedTheme.ledger.color(.dim))
            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous).fill(ThemeOverlay.selection)
            ContainerRelativeShape().fill(ThemeExtra("plateInk")).shadow(color: ThemeOverlay.shadowColor, radius: Space.s)
            Text("Labels").foregroundStyle(.primary).background(.secondary.opacity(0.1))
            Text(".foregroundStyle(.red) and Color.blue in a string are fine").foregroundStyle(.white)
            Button("Delete", role: .destructive) {}.tint(ThemeColor.danger)
            Chip("Tone", tone: .warning).background(ThemeColor.warning.soft(), in: Capsule())
            FilterChip("Fruit", isOn: true, look: .soft) {}.shadow(color: ThemeOverlay.liftColor, radius: Space.s)
            Text(Mood.blue.rawValue + Mood.orange.rawValue).fill(tone: .red)
            // .cornerRadius( and .tabItem in a comment are fine; so is .fill(.red)
        }
    }
}
