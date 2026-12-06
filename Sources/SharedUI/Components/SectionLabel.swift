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

/// A section label you tap to fold its group away: the label and count with a chevron at the end that points down
/// while the group is closed and turns up when it is open. `CollapsibleSectionLabel("Done", count: 12,
/// isExpanded: $showDone)`, then `if showDone { RowGroup { … } }`. In a `List`, use `DisclosureSection`.
///
/// `.action("Add to Todo", systemImage: "plus") { … }` puts an icon button at the end, beside the chevron: a group
/// header's "+".
public struct CollapsibleSectionLabel: View {
    let title: String
    let count: Int?
    @Binding var isExpanded: Bool
    private var trailingAction: (label: String, systemImage: String, action: () -> Void)?

    public init(_ title: String, count: Int? = nil, isExpanded: Binding<Bool>) {
        self.title = title
        self.count = count
        _isExpanded = isExpanded
    }

    /// An icon button at the end of the label, outside the part that folds: `label` is what VoiceOver reads.
    public func action(_ label: String, systemImage: String, perform action: @escaping () -> Void) -> Self {
        var copy = self
        copy.trailingAction = (label, systemImage, action)
        return copy
    }

    public var body: some View {
        HStack(spacing: Space.xs) {
            toggle
            if let trailingAction {
                Button(action: trailingAction.action) {
                    Image(systemName: trailingAction.systemImage)
                        .textRole(.footnote, weight: .semibold)
                        .foregroundStyle(ThemeColor.accent)
                        .frame(minWidth: Target.minimum, minHeight: Target.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(trailingAction.label)
            }
        }
    }

    private var toggle: some View {
        Button { withAnimation(Motion.standard) { isExpanded.toggle() } } label: {
            HStack(spacing: Space.s) {
                SectionLabel(title, count: count)
                Spacer(minLength: 0)
                // Down while closed, turning up when open: a right chevron in a list reads as "opens a screen".
                Image(systemName: "chevron.down")
                    .textRole(.caption, weight: .semibold)
                    .foregroundStyle(ThemeColor.dim)
                    .rotationEffect(.degrees(isExpanded ? -180 : 0))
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

/// A section of a `List` or `Form` you fold away with its header: a `CollapsibleSectionLabel` over rows that stay
/// rows of their own, so their swipe actions, context menus and separators work. A `DisclosureGroup` in a list puts
/// all of its content in one row; use this there instead.
///
/// ```swift
/// DisclosureSection("Not taking every day", count: others.count, isExpanded: $showOthers) {
///     ForEach(others) { row($0) }
/// }
/// ```
public struct DisclosureSection<Content: View>: View {
    let title: String
    let count: Int?
    @Binding var isExpanded: Bool
    let content: Content

    public init(_ title: String, count: Int? = nil, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self.title = title
        self.count = count
        _isExpanded = isExpanded
        self.content = content()
    }

    public var body: some View {
        Section {
            if isExpanded { content }
        } header: {
            CollapsibleSectionLabel(title, count: count, isExpanded: $isExpanded).textCase(nil)
        }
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

#if !os(watchOS)
/// Draws a `DisclosureGroup` as the theme's collapsible group: its label in the section-label look (or the label you
/// give it) with a chevron at the end that points down while closed and turns up when open, a 44 pt target, and the
/// content under it. Set it once for the app or a screen: `.disclosureGroupStyle(.themed)`. Not on watchOS, which has no disclosure styles.
public struct ThemedDisclosureGroupStyle: DisclosureGroupStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Motion.standard) { configuration.isExpanded.toggle() }
            } label: {
                HStack(spacing: Space.s) {
                    configuration.label
                        .textRole(.callout, weight: .semibold)
                        .foregroundStyle(ThemeColor.text)
                    Spacer(minLength: 0)
                    // Down while closed, turning up when open: a right chevron in a list reads as "opens a screen".
                    Image(systemName: "chevron.down")
                        .textRole(.caption, weight: .semibold)
                        .foregroundStyle(ThemeColor.dim)
                        .rotationEffect(.degrees(configuration.isExpanded ? -180 : 0))
                }
                .frame(minHeight: Target.minimum)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(configuration.isExpanded ? "Expanded" : "Collapsed")
            if configuration.isExpanded {
                configuration.content
                    .transition(.opacity)
            }
        }
    }
}

public extension DisclosureGroupStyle where Self == ThemedDisclosureGroupStyle {
    static var themed: ThemedDisclosureGroupStyle { ThemedDisclosureGroupStyle() }
}
#endif
