import SwiftUI
import Testing
@testable import SharedUI

/// Components laid out for real, in a hosting controller, rather than their constants checked: the sizes a finger
/// and a reader at a large text size actually get. Run on macOS by `swift test` and on the iOS simulator in CI,
/// where the iPhone sizes apply.
@MainActor
struct RenderedLayoutTests {
    func size(_ view: some View, width: CGFloat = 390, typeSize: DynamicTypeSize = .large) -> CGSize {
        let root = view.sharedTheme(.forge).environment(\.dynamicTypeSize, typeSize)
        #if os(macOS)
        return NSHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #else
        return UIHostingController(rootView: root).sizeThatFits(in: CGSize(width: width, height: 10000))
        #endif
    }

    @Test func aFilterChipTakesItsTapAreaInLayout() {
        let chip = FilterChip("Unread", isOn: true) {}
        #expect(size(chip.fixedSize()).height == FilterChip.hitHeight(.regular))
        #if os(iOS)
        #expect(size(chip.fixedSize()).height == Target.minimum)
        #endif
    }

    /// Selecting a chip draws its label semibold, but the chip keeps the size it had, so a wrapping bar of chips
    /// doesn't reflow as you tap them: with an icon, a count, a trailing symbol, in every look and at large text.
    @Test func aFilterChipKeepsItsSizeOnAndOff() {
        typealias Make = (Bool) -> FilterChip
        let chips: [(String, Make)] = [
            ("plain", { FilterChip("Wednesday", isOn: $0) {} }),
            ("icon", { FilterChip("Starred", systemImage: "star.fill", isOn: $0) {} }),
            ("count", { FilterChip("Produce", detail: "14", isOn: $0, look: .soft, strikesWhenOff: true) {} }),
            ("trailing", { FilterChip("Sort by name", trailingSystemImage: "chevron.down", isOn: $0, look: .outlined) {} }),
            ("tint", { FilterChip("Art and craft", isOn: $0) {}.tint("topicMaking") }),
        ]
        for typeSize in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility3] {
            for (name, make) in chips {
                let off = size(make(false).fixedSize(), typeSize: typeSize)
                let on = size(make(true).fixedSize(), typeSize: typeSize)
                #expect(on == off, "\(name) at \(typeSize): off \(off), on \(on)")
            }
        }
    }

    @Test func buttonsAreAtLeastATargetTall() {
        for style in [PrimaryButtonStyle(), PrimaryButtonStyle(compact: true), PrimaryButtonStyle(compact: true, capsule: true)] {
            #expect(size(Button("Start") {}.buttonStyle(style)).height >= Target.minimum)
        }
        #expect(size(Button("Add") {}.buttonStyle(.secondary)).height >= Target.minimum)
    }

    @Test func aPrimaryButtonFillsTheWidthUnlessCompact() {
        #expect(size(Button("Save") {}.buttonStyle(.primary), width: 300).width == 300)
        #expect(size(Button("Save") {}.buttonStyle(.primary(compact: true)), width: 300).width < 200)
    }

    /// A full-width capsule is a 44 pt capsule; only a compact one is the 32 pt pill (in a 44 pt tap area).
    @Test func aFullWidthCapsuleIsFullHeight() {
        let full = size(Button("Start workout") {}.buttonStyle(.primary(capsule: true)), width: 300)
        #expect(full.width == 300 && full.height == Target.minimum)
        #expect(ButtonMetrics.drawnHeight(.regular, capsule: true, fills: true) == Target.minimum)
        #expect(ButtonMetrics.drawnHeight(.regular, capsule: true, fills: false) == ButtonMetrics.pillHeight)
    }

    /// Glass cards keep the card's padding; their corners are the theme's, not the layout's concern.
    @Test func aGlassCardKeepsItsPadding() {
        let text = size(Text("Bench").fixedSize())
        let card = size(Text("Bench").fixedSize().cardSurface(.compact, hugsContent: true))
        #expect(card.height == text.height + 2 * CardDensity.compact.padding)
    }

    @Test func statTilesStackAtAccessibilitySizes() {
        let row = StatTileRow {
            StatTile("12", label: "Sets")
            StatTile("4,820 kg", label: "Volume")
            StatTile("48:10", label: "Time")
        }
        let normal = size(row)
        let large = size(row, typeSize: .accessibility3)
        #expect(large.height > normal.height * 2.5, "\(normal) → \(large)")
    }

    @Test func iconTilesGrowWithTheText() {
        let tile = IconTile(systemImage: "trophy.fill")
        #expect(size(tile).width == IconTile.side)
        #if os(iOS)
        // The Mac has no Dynamic Type, so the tile only grows on iPhone and iPad.
        #expect(size(tile, typeSize: .accessibility2).width > IconTile.side)
        #endif
    }

    @Test func aCardPadsItsContent() {
        let content = Color.clear.frame(width: 100, height: 40)
        #expect(size(Card { content }.fixedSize()).height == 40 + 2 * CardDensity.regular.padding)
        #expect(size(content.cardSurface(.compact).fixedSize()).height == 40 + 2 * CardDensity.compact.padding)
        #expect(size(content.cardSurface(.roomy).fixedSize()).height == 40 + 2 * CardDensity.roomy.padding)
    }

    /// The edit highlight draws around a row without moving it.
    @Test func anEditHighlightKeepsTheRowsSize() {
        let row = Color.clear.frame(width: 100, height: 24)
        #expect(size(row.editHighlight(isEditing: true).fixedSize()) == size(row.fixedSize()))
        #expect(size(row.editHighlight(isEditing: false, isHovered: true).fixedSize()) == size(row.fixedSize()))
    }

    @Test func the057ControlsAreAtLeastATargetTall() {
        let pill = SegmentedPill("Status", selection: .constant("Want"), options: ["Want", "Reading", "Read", "Gave up"]) { $0 }
        #expect(size(pill).height >= Target.minimum)
        #expect(size(UndoToast("Undo delete", systemImage: "arrow.uturn.backward", action: {}, onDismiss: {}).fixedSize()).height >= Target.minimum)
        #expect(size(Scrubber(value: 0.4, accessibilityLabel: "Position", onCommit: { _ in })).height == Target.minimum)
        #expect(size(ProgressLine(0.4, thickness: 3)).height == 3)
    }

    /// At a large text size a long label wraps and the pill grows; the segments stay equal, so the thumb still
    /// covers the chosen one.
    @Test func aPillsSegmentsStayEqualWhenALabelWraps() {
        let options = ["Want", "Reading", "Read", "Gave up on it"]
        let pill = SegmentedPill("Status", selection: .constant("Read"), options: options) { $0 }
        #if os(iOS)
        #expect(size(pill, width: 320, typeSize: .accessibility3).height > size(pill, width: 320).height)
        #endif
        let labels = options.map { Text($0).textRole(.secondary).lineLimit(2) }
        let layout = EqualSegments {
            ForEach(Array(labels.enumerated()), id: \.offset) { $0.element }
        }
        #expect(size(layout, width: 320).width == 320)
    }
}
