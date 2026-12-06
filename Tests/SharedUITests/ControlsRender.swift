import SwiftUI
import Testing
@testable import SharedUI

/// Renders the dropdowns, filters and table controls in two very different themes (Stacks dark and Sprig light, and
/// each in its other appearance) to PNGs for a person to look at, only when SHARED_UI_RENDER_TO is set. Hosted in a
/// window, as the app would draw them (ImageRenderer leaves out platform controls and hides Mac-only drawing bugs).
@MainActor
struct ControlsRender {
    enum Layout: String, CaseIterable { case list, grid }

    struct Sheet: View {
        @State private var genres: Set<String> = ["Fiction", "Essays", "Poetry"]
        @State private var within: Int? = 30
        @State private var shelf: String?
        @State private var sort = "Recently added"
        @State private var ascending = false
        @State private var status = "In progress"
        @State private var category = "Groceries"
        @State private var layout = Layout.list
        @State private var range = "Week"
        @State private var picked: Set<String> = ["The Glass Orchard", "Salt & Sourdough"]
        @State private var expanded = true
        @State private var tags: Set<String> = ["Fiction", "Essays"]
        @State private var color = "Teal"
        let books = [("The Glass Orchard", "Fiction", "$18.50"), ("Salt & Sourdough", "Cooking", "$28.00"),
                     ("Northern Rail Atlas", "History", "$34.00"), ("Field Notes on Moss", "Science", "$22.00")]
        let categories = [OptionSection("Bills", options: ["Rent", "Utilities", "Phone"]),
                          OptionSection("Everyday", options: ["Groceries", "Dining out", "Coffee", "Transit"])]

        var body: some View {
            VStack(alignment: .leading, spacing: Space.l) {
                SectionLabel("Filter bar")
                FilterBar(count: "12 shown", clear: {}) {
                    MenuChip("Genre", selection: $genres, options: ["Fiction", "Essays", "Poetry", "History"]) { $0 }
                    MenuChip("Within", selection: $within, options: [15, 30, 60]) { "Within \($0) min" }
                    MenuChip("Shelf", selection: $shelf, options: ["Reading", "Up next"]) { $0 }
                    FilterChip("Unread", isOn: false) {}
                } trailing: {
                    SortMenu(selection: $sort, options: ["Recently added", "Title", "Author"], ascending: $ascending,
                             resting: "Title") { $0 }
                }
                .padding(.horizontal, -Space.l)
                FilterBar(count: "48 shown") {
                    MenuChip("Genre", selection: .constant(Set<String>()), options: ["Fiction"]) { $0 }
                    MenuChip("Length", selection: .constant(Int?.none), options: [1]) { "\($0)" }
                } trailing: {
                    SortMenu(selection: $sort, options: ["Recently added"], ascending: $ascending) { $0 }
                }
                .filterBarStyle(.inline)
                .padding(.horizontal, -Space.l)
                FilterBar {
                    ForEach(["Tech", "Ideas", "Life", "Making", "Science", "History", "Other"], id: \.self) {
                        FilterChip($0, isOn: $0 == "Ideas") {}
                    }
                }
                .filterBarStyle(.wrapping)
                .filterBarGutter(0)

                SectionLabel("Dropdowns")
                HStack(spacing: Space.s) {
                    Dropdown("Status", selection: $status, options: ["Want to read", "In progress", "Finished"]) { $0 }
                        .optionImage { $0 == "Finished" ? "checkmark.circle" : "circle.dashed" }
                    Dropdown("Category", selection: $category, sections: categories) { $0 }.searchable()
                    Dropdown("Colour", selection: $color, options: ["Teal", "Amber", "Rose"]) { $0 }
                        .optionColor { ["Teal": Color.teal, "Amber": .orange, "Rose": .pink][$0] }
                        .dropdownStyle(.valueOnly)
                    Dropdown("Colour", selection: $color, options: ["Teal", "Amber", "Rose"]) { $0 }
                        .optionColor { ["Teal": Color.teal, "Amber": .orange, "Rose": .pink][$0] }
                        .dropdownStyle(.swatch)
                }
                RowGroup {
                    PickerRow("Status", selection: $status, options: ["Want to read", "In progress", "Finished"]) { $0 }
                        .keyHint("S")
                    PickerRow("Category", selection: $category, sections: categories) { $0 }.searchable()
                    MultiPickerRow("Tags", selection: $tags, options: ["Fiction", "Essays", "Poetry"]) { $0 }
                        .optionColor { $0 == "Fiction" ? .teal : .orange }.keyHint("L")
                    MultiPickerRow("Shelves", selection: .constant(Set<String>()), options: ["Reading"]) { $0 }
                    PopoverRow("Due date", value: "Yesterday") { Text("Calendar") }.valueTint(ThemeColor.danger).keyHint("D")
                    PopoverRow("Parent", value: nil) { Text("Issues") }
                    ListRow("Notes", value: "3").keyHint("N")
                    ToggleRow("Work", subtitle: "Work account", isOn: .constant(true)) {
                        OptionMark(image: nil, color: .teal)
                    }
                    PickerRow("Coloring", selection: $status, options: ["Want to read", "In progress", "Finished"]) { $0 }
                        .compact()
                    DisclosureGroup("Repeating") { Text("Weekly") }.disclosureGroupStyle(.themed)
                    HStack(spacing: Space.m) {
                        CheckBoxMark(isOn: false)
                        CheckBoxMark(isOn: true)
                        CheckBoxMark(isOn: false).checkBoxStyle(.done)
                        CheckBoxMark(isOn: true).checkBoxStyle(.done)
                        CheckBoxMark(isOn: false).checkBoxStyle(.done(ring: ThemeColor.dim, tickScale: 14.0 / 22))
                        CheckBoxMark(isOn: true).checkBoxStyle(.done(ring: ThemeColor.dim, tickScale: 14.0 / 22))
                    }
                }

                SectionLabel("Segments")
                HStack(spacing: Space.s) {
                    SegmentedPill("Layout", selection: $layout, options: Layout.allCases) { $0.rawValue }
                        .segmentImage(iconOnly: true) { $0 == .list ? "list.bullet" : "square.grid.2x2" }
                        .frame(width: 120)
                        .controlSize(.small)
                    SegmentedPill("Range", selection: $range, options: ["Day", "Week", "Month", "Quarter", "Year", "All time"]) { $0 }
                }

                SectionLabel("Table")
                VStack(spacing: 0) {
                    SelectionBar(count: picked.count, onClear: { picked = [] }) {
                        Button("Approve") {}
                        Button("Categorize", systemImage: "chevron.down") {}.labelStyle(.titleOnly)
                        Button("Delete", systemImage: "trash") {}
                    }
                    .padding(Space.s)
                    ColumnHeaderRow {
                        Color.clear.frame(width: CheckBox.size, height: 1)
                        ColumnHeader("Title", isSorted: true, ascending: true) {}
                        ColumnHeader("Category") {}
                        ColumnHeader("Amount", alignment: .trailing) {}
                    }
                    ForEach(Array(books.enumerated()), id: \.offset) { index, book in
                        HStack(spacing: Space.m) {
                            CheckBox(isOn: Binding(get: { picked.contains(book.0) }, set: { _ in }), label: "Select \(book.0)")
                                .frame(width: CheckBox.size)
                            Text(book.0).textRole(.callout, weight: .semibold).foregroundStyle(ThemeColor.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(book.1).textRole(.callout).foregroundStyle(ThemeColor.dim)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(book.2).textRole(.figureCallout).foregroundStyle(ThemeColor.text)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .padding(.horizontal, Space.l)
                        .frame(minHeight: 36)
                        .background(picked.contains(book.0) ? AnyShapeStyle(ThemeOverlay.selection)
                            : index.isMultiple(of: 2) ? AnyShapeStyle(.clear) : AnyShapeStyle(ThemeOverlay.band))
                    }
                    TableFooter("4 rows", note: "Updated just now")
                }
                .cardSurface(.rows)

                CollapsibleSectionLabel("Up next", count: 3, isExpanded: $expanded).action("Add a book", systemImage: "plus") {}
                FlowLayout {
                    ForEach(["Essays", "Fiction", "Poetry", "History", "Science", "Cooking", "Travel", "Art"], id: \.self) { name in
                        FilterChip(name, isOn: genres.contains(name), look: .soft) {}
                    }
                }
            }
            .padding(Space.l)
            .frame(width: 560)
            .background(ThemeColor.background)
        }
    }

    struct ListSheet: View {
        @State private var category = "Groceries"
        var body: some View {
            OptionList("Categories", selection: $category,
                       sections: [OptionSection("Suggested", options: ["Dining out", "Groceries", "Transit"]),
                                  OptionSection("Bills", options: ["Rent", "Utilities", "Phone", "Internet"])]) { $0 }
                .frame(width: 320, height: 420)
        }
    }

    func png(_ view: some View, size: CGSize) throws -> Data {
        #if os(macOS)
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        host.frame = CGRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        return try #require(rep.representation(using: .png, properties: [:]))
        #else
        let host = UIHostingController(rootView: view)
        let window = UIWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let image = UIGraphicsImageRenderer(bounds: host.view.bounds).image { _ in
            host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
        }
        return try #require(image.pngData())
        #endif
    }

    @Test func render() throws {
        guard let dir = ProcessInfo.processInfo.environment["SHARED_UI_RENDER_TO"] else { return }
        #if os(macOS)
        let platform = "mac"
        #else
        let platform = "iphone"
        #endif
        for theme in [SharedTheme.stacks, .sprig] {
            for (name, scheme) in [("dark", ColorScheme.dark), ("light", .light)] {
                let sheet = Sheet().sharedTheme(theme).environment(\.colorScheme, scheme)
                let fitted = NSHostingSize.of(sheet)
                try png(sheet, size: fitted).write(to: URL(fileURLWithPath: "\(dir)/controls-\(platform)-\(theme.name.lowercased())-\(name).png"))
                try png(ListSheet().sharedTheme(theme).environment(\.colorScheme, scheme), size: CGSize(width: 320, height: 420))
                    .write(to: URL(fileURLWithPath: "\(dir)/optionlist-\(platform)-\(theme.name.lowercased())-\(name).png"))
            }
        }
    }
}

@MainActor
enum NSHostingSize {
    static func of(_ view: some View) -> CGSize {
        #if os(macOS)
        let size = NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 560, height: 10000))
        #else
        let size = UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 560, height: 10000))
        #endif
        return CGSize(width: 560, height: ceil(size.height))
    }
}
