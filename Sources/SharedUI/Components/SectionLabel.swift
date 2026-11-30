import SwiftUI

/// The small-capitals label over a group of content, with an optional count: "NEW RECORDS  3".
/// In a `List`, pass it as the section header: `Section { … } header: { SectionLabel("New records") }`.
public struct SectionLabel: View {
    let title: String
    let count: Int?

    public init(_ title: String, count: Int? = nil) {
        self.title = title
        self.count = count
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(title).textRole(.label)
            if let count { Text(count, format: .number).textRole(.caption).monospacedDigit() }
        }
        .foregroundStyle(ThemeColor.dim)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Section label") {
    VStack(alignment: .leading, spacing: Space.m) {
        SectionLabel("New records", count: 3)
        SectionLabel("History")
    }
    .padding(Space.l)
    .sharedTheme(.midnightSun)
}
