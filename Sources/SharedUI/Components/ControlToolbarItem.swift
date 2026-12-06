import SwiftUI

#if !os(watchOS)
// watchOS toolbars have no shared glass background to hide.

/// A toolbar item for a control that draws its own ground: a `SegmentedPill`, `MenuChip` or `Dropdown` at
/// `.controlSize(.small)`. From iOS and macOS 26 the toolbar puts a glass platter behind each item, which washes out a
/// themed track (pale grey and tan in Stacks); this item hides the platter there and is a plain `ToolbarItem` before.
/// A view can't reach the item it sits in, so the toolbar has to say it.
///
/// ```swift
/// .toolbar {
///     ControlToolbarItem(placement: .primaryAction) {
///         SegmentedPill("View", selection: $layout, options: Layout.allCases) { $0.name }
///             .segmentImage(iconOnly: true) { $0.symbol }
///             .controlSize(.small)
///     }
/// }
/// ```
public struct ControlToolbarItem<Content: View>: ToolbarContent {
    let placement: ToolbarItemPlacement
    let content: Content

    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {
        self.placement = placement
        self.content = content()
    }

    public var body: some ToolbarContent {
        if #available(iOS 26, macOS 26, *) {
            ToolbarItem(placement: placement) { content }.sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: placement) { content }
        }
    }
}
#endif
