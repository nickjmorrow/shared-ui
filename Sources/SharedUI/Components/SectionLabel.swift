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

/// A section label you tap to fold its group away: the label and count with a chevron at the end that turns down
/// when the group is open. `CollapsibleSectionLabel("Done", count: 12, isExpanded: $showDone)`, then
/// `if showDone { RowGroup { … } }`.
public struct CollapsibleSectionLabel: View {
    let title: String
    let count: Int?
    @Binding var isExpanded: Bool

    public init(_ title: String, count: Int? = nil, isExpanded: Binding<Bool>) {
        self.title = title
        self.count = count
        _isExpanded = isExpanded
    }

    public var body: some View {
        Button { withAnimation(Motion.standard) { isExpanded.toggle() } } label: {
            HStack(spacing: Space.s) {
                SectionLabel(title, count: count)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .textRole(.caption, weight: .semibold)
                    .foregroundStyle(ThemeColor.dim)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .frame(minHeight: Target.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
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
