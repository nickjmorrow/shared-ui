import Foundation
import SharedUI
import SwiftUI
import Testing

struct LayoutTests {
    @Test func nestedRadiusIsConcentric() {
        #expect(Radius.nested(in: 20, padding: 8) == 12)
        #expect(Radius.nested(in: Radius.card, padding: Space.l) == 0)
    }

    @Test func spacingScaleIncreases() {
        let scale = [Space.xxs, Space.xs, Space.s, Space.m, Space.l, Space.xl, Space.xxl]
        #expect(scale == scale.sorted())
        #expect(Set(scale).count == scale.count)
    }

    @Test func minimumTargetIsApples() { #expect(Target.minimum == 44) }
}

struct MotionTests {
    @Test func reduceMotionSwapsToTheFade() {
        #expect(Motion.resolved(Motion.settle, reduceMotion: true) == Motion.reduced)
        #expect(Motion.resolved(Motion.settle, reduceMotion: false) == Motion.settle)
    }

    @Test func pressScaleStaysSubtle() { #expect((0.95...0.98).contains(Motion.pressScale)) }
}

struct TextRoleTests {
    @Test func everyRoleIsADynamicTypeStyle() {
        // Each role maps to a text style (so it scales), and roles don't silently share a style and weight.
        let pairs = TextRole.allCases.map { "\($0.style)-\($0.weight)-\($0.isFigure)" }
        #expect(Set(pairs).count == TextRole.allCases.count)    // a figure shares a style with text but has tabular digits
    }

    @Test func labelIsSmall() { #expect(TextRole.label.style == .caption2) }

    @Test func columnHeaderIsASemiboldCaption() {
        #expect(TextRole.columnHeader.style == .caption)
        #expect(TextRole.columnHeader.weight == .semibold)
        #expect(!TextRole.columnHeader.isFigure)
    }

    @Test func figureSmallIsACaptionFigureInTheThemesDesign() {
        #expect(TextRole.figureSmall.style == .caption && TextRole.figureSmall.weight == .regular)
        #expect(TextRole.figureSmall.isFigure)
        #expect(TextRole.figureSmall.design(in: .ledger) == .monospaced)
        #expect(TextRole.figureSmall.design(in: .coinbox) == .rounded)
    }

    @Test func figuresTakeTheThemesFigureDesign() {
        #expect(TextRole.figure.design(in: .coinbox) == .rounded)
        #expect(TextRole.figureMedium.design(in: .coinbox) == .rounded)
        #expect(TextRole.figureLarge.design(in: .coinbox) == .rounded)
        #expect(TextRole.figure.design(in: .forge) == .default)
        #expect(TextRole.body.design(in: .coinbox) == .default)
        #expect(TextRole.figureMedium.style == .title3 && TextRole.figureMedium.weight == .semibold)
    }
}

struct ChipTests {
    @Test func tonesMapToRoles() {
        #expect(Chip.Tone.neutral.role == .dim)
        #expect(Chip.Tone.accent.role == .accent)
        #expect(Set(Chip.Tone.allCases.map(\.role)).count == Chip.Tone.allCases.count)
    }
}
