import SwiftUI

/// Lays its children out in rows that wrap, like words: a set of chips or tags that may not fit on one line.
/// Rows are `spacing` apart, items in a row `itemSpacing` apart; `alignment` places each row.
///
/// ```swift
/// FlowLayout { ForEach(topics) { FilterChip($0.name, isOn: …) { … } } }
/// ```
public struct FlowLayout: Layout {
    public var spacing: CGFloat
    public var itemSpacing: CGFloat
    public var alignment: HorizontalAlignment

    public init(spacing: CGFloat = Space.s, itemSpacing: CGFloat = Space.s, alignment: HorizontalAlignment = .leading) {
        self.spacing = spacing
        self.itemSpacing = itemSpacing
        self.alignment = alignment
    }

    /// The rows: each item's index and size, wrapped at `width`. An item wider than the width gets a row of its own,
    /// offered the whole width.
    func rows(_ sizes: [CGSize], width: CGFloat) -> [[(index: Int, size: CGSize)]] {
        var rows: [[(index: Int, size: CGSize)]] = [[]]
        var x: CGFloat = 0
        for (index, size) in sizes.enumerated() {
            let size = CGSize(width: min(size.width, width), height: size.height)
            if !rows[rows.count - 1].isEmpty, x + itemSpacing + size.width > width {
                rows.append([])
                x = 0
            }
            x += (rows[rows.count - 1].isEmpty ? 0 : itemSpacing) + size.width
            rows[rows.count - 1].append((index, size))
        }
        return rows.filter { !$0.isEmpty }
    }

    private func span(_ row: [(index: Int, size: CGSize)]) -> CGFloat {
        let widths: CGFloat = row.map(\.size.width).reduce(0, +)
        return widths + itemSpacing * CGFloat(max(row.count - 1, 0))
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let width = proposal.width ?? sizes.reduce(0) { $0 + $1.width + itemSpacing }
        let rows = rows(sizes, width: width)
        // Typed steps: as one expression, the CI runner's compiler gives up type-checking it.
        let rowHeights: [CGFloat] = rows.map { row in row.map(\.size.height).max() ?? 0 }
        let gaps: CGFloat = spacing * CGFloat(max(rows.count - 1, 0))
        let height: CGFloat = rowHeights.reduce(0, +) + gaps
        let rowWidths: [CGFloat] = rows.map { row in span(row) }
        let used: CGFloat = rowWidths.max() ?? 0
        return CGSize(width: proposal.width ?? used, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var y = bounds.minY
        for row in rows(sizes, width: bounds.width) {
            let rowWidth: CGFloat = span(row)
            let rowHeight: CGFloat = row.map(\.size.height).max() ?? 0
            var x = switch alignment {
            case .center: bounds.minX + (bounds.width - rowWidth) / 2
            case .trailing: bounds.maxX - rowWidth
            default: bounds.minX
            }
            for item in row {
                subviews[item.index].place(at: CGPoint(x: x, y: y + (rowHeight - item.size.height) / 2),
                                           proposal: ProposedViewSize(item.size))
                x += item.size.width + itemSpacing
            }
            y += rowHeight + spacing
        }
    }
}
