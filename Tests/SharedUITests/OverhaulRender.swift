import SwiftUI
import Testing
@testable import SharedUI

/// Renders the overhaul's pieces to a PNG for a person to look at, only when SHARED_UI_RENDER_TO is set.
@MainActor
struct OverhaulRender {
    @Test func render() throws {
        guard let dir = ProcessInfo.processInfo.environment["SHARED_UI_RENDER_TO"] else { return }
        for (name, scheme) in [("dark", ColorScheme.dark), ("light", .light)] {
            let view = VStack(alignment: .leading, spacing: Space.m) {
                SectionLabel("Today's items", count: 8)
                RowGroup {
                    ListRow("Title only row")
                    ListRow("Sourdough focaccia", subtitle: "Updated 2 hours ago · Baking")
                    ListRow("Groceries budget", value: "$420.00")
                    ListRow("Reading goals", value: "24 books", chevron: true, isSelected: true)
                    ListRow("Row with IconTile", subtitle: "30 pt tinted square", chevron: true, leading: { IconTile(systemImage: "book", tone: .info) })
                    CheckRow("Renew library card", value: "Done", isDone: .constant(true))
                    CheckRow("Prep Sunday meal list", value: "Today", isDone: .constant(false))
                    StepperRow("Target sets", subtitle: "4 sets", value: .constant(4))
                }
                Card { VStack(alignment: .leading, spacing: Space.m) { CardHeader("Monthly summary", actionTitle: "See all") {}; Text("Body").foregroundStyle(ThemeColor.dim) } }
                Notice("iCloud backup ready", message: "Your recipes and notes sync automatically.")
                Notice("Budget near limit", message: "Dining out has reached 92%.", tone: .warning, onDismiss: {})
                HStack(spacing: Space.l) {
                    Button {} label: { Image(systemName: "bell") }.buttonStyle(.icon).badgeCount(3)
                    Button {} label: { Image(systemName: "plus") }.buttonStyle(.icon(prominent: true))
                    ProgressRing(0.74)
                    CollapsibleSectionLabel("Done", count: 3, isExpanded: .constant(false))
                }
                SheetHeader("Edit entry", onCancel: {}, onDone: {}).background(ThemeColor.bar)
            }
            .padding(Space.l)
            .frame(width: 390)
            .background(ThemeColor.background)
            .sharedTheme(.midnightSun)
            .environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            #if os(macOS)
            let image = try #require(renderer.nsImage)
            let tiff = try #require(image.tiffRepresentation)
            let data = try #require(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
            try data.write(to: URL(fileURLWithPath: "\(dir)/overhaul-\(name).png"))
            #endif
        }
    }
}
