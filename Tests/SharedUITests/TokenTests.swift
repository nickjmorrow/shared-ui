import Foundation
import SwiftUI
import Testing
@testable import SharedUI

struct ButtonInkTests {
    @Test func aDestructiveSecondaryButtonReadsAsDanger() {
        #expect(ButtonBody.ink(primary: false, destructive: true, isEnabled: true) == .danger)
        #expect(ButtonBody.ink(primary: false, destructive: false, isEnabled: true) == .accent)
        #expect(ButtonBody.ink(primary: true, destructive: true, isEnabled: true) == .onAccent)
        #expect(ButtonBody.ink(primary: false, destructive: true, isEnabled: false) == .faint)
    }

    @Test func aDestructiveSecondaryButtonDiffersInFormNotOnlyHue() {
        #expect(ButtonBody.outline(primary: false, destructive: true, isEnabled: true) == .danger)
        #expect(ButtonBody.outline(primary: false, destructive: false, isEnabled: true) == nil)
        #expect(ButtonBody.outline(primary: true, destructive: true, isEnabled: true) == nil)
        #expect(ButtonBody.outline(primary: false, destructive: true, isEnabled: false) == nil)
    }

    @Test func dangerReadsOnASecondaryButtonsFill() {
        for theme in SharedTheme.all {
            for swatch in [theme.dark, theme.light].compactMap(\.self) {
                #expect(swatch.danger.contrast(with: swatch.field) >= 3, "\(theme.name)")
            }
        }
    }
}

struct OverlayTests {
    @Test func overlaysTintWithARoleOrBlack() {
        #expect(ThemeOverlay.selection.role == .accent)
        #expect(ThemeOverlay.band.role == .line)
        #expect(ThemeOverlay.allCases.filter { $0.role == nil } == [.scrim, .shadow, .lift])
    }

    @Test func bandShowsOnTheGroundAndOnACard() {
        // The band is decoration, but it must be visible: the blended fill differs from what it sits on.
        for theme in SharedTheme.all {
            let swatch = theme.dark
            for ground in [swatch.background, swatch.card] {
                #expect(swatch.line.blended(over: ground, opacity: ThemeOverlay.band.opacity) != ground, "\(theme.name)")
            }
        }
    }

    @Test func onlyAlmanacTintsItsBand() {
        for theme in SharedTheme.all where theme.name != "Almanac" {
            #expect(!theme.hasOwnBand, "\(theme.name)")
            for scheme in [ColorScheme.dark, .light] {
                #expect(theme.bandTint(for: scheme) == SharedTheme.BandTint(theme.swatch(for: scheme).line, opacity: 0.45), "\(theme.name)")
            }
        }
        #expect(SharedTheme.almanac.bandTint(for: .dark) == SharedTheme.BandTint(RGB(0xC2A453), opacity: 0.14))
        #expect(SharedTheme.almanac.bandTint(for: .light) == SharedTheme.BandTint(RGB(0xD9A441), opacity: 0.18))
    }

    @Test func textReadsOnATintedBandAndTheBandShows() {
        for theme in SharedTheme.all where theme.hasOwnBand {
            for scheme in [ColorScheme.dark, .light] where scheme == .dark || !theme.isDarkOnly {
                let swatch = theme.swatch(for: scheme), tint = theme.bandTint(for: scheme)
                for ground in [swatch.background, swatch.card] {
                    let band = tint.color.blended(over: ground, opacity: tint.opacity)
                    #expect(swatch.text.contrast(with: band) >= 7, "\(theme.name) \(scheme) text")
                    #expect(swatch.dim.contrast(with: band) >= 4.5, "\(theme.name) \(scheme) dim")
                    // A column fill has to be seen: at least 1.12:1 against what it sits on.
                    #expect(band.contrast(with: ground) >= 1.12, "\(theme.name) \(scheme) shows")
                }
            }
        }
    }

    @Test func motionDurationsStayShort() {
        #expect([Motion.reducedDuration, Motion.pressDuration, Motion.standardDuration, Motion.settleDuration] == [0.12, 0.15, 0.28, 0.4])
    }
}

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

    @Test func radiusScaleIncreases() {
        let scale = [Radius.xxs, Radius.xs, Radius.small, Radius.control, Radius.card, Radius.widgetInset, Radius.sheet, Radius.widget]
        #expect(scale == scale.sorted() && Set(scale).count == scale.count)
        #expect(Radius.xxs == 2 && Radius.xs == 4)
        #expect(Radius.nested(in: Radius.widget, padding: 6) == Radius.widgetInset)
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
        let pairs = TextRole.allCases.map { "\($0.style)-\($0.weight)-\($0.isFigure)-\($0.isTitle)" }
        #expect(Set(pairs).count == TextRole.allCases.count)    // a figure shares a style with text but has tabular digits
    }

    @Test func newRolesSitWhereTheirNamesSay() {
        #expect(TextRole.callout.style == .callout && TextRole.callout.weight == .regular)
        #expect(TextRole.figureCallout.style == .callout && TextRole.figureCallout.isFigure)
        #expect(TextRole.figureSecondary.style == .subheadline && TextRole.figureSecondary.isFigure)
        #expect(TextRole.figureFootnote.style == .footnote && TextRole.figureFootnote.isFigure)
        #expect(TextRole.titleSmall.style == .title3 && TextRole.titleSmall.isTitle)
        #expect(TextRole.titleSmall.design(in: .ledger) == .serif)
        #expect(TextRole.fine.style == .caption2 && TextRole.fine.weight == .regular && !TextRole.fine.isFigure)
        #expect(!TextRole.body.isFigure && !TextRole.body.isTitle)
    }

    @Test func heroFigureIsFiftyTwoPointBold() {
        #expect(TextRole.figureHero.baseSize == 52 && TextRole.figureHero.weight == .bold)
        #expect(TextRole.figureHero.style == .largeTitle && TextRole.figureHero.isFigure)
        #expect(TextRole.figureHero.design(in: .coinbox) == .rounded)
    }

    @Test func baseSizesAreThePlatformsAndNeverUnderTen() {
        for role in TextRole.allCases { #expect(role.baseSize >= 10, "\(role)") }
        #expect(TextRole.display.baseSize > TextRole.title.baseSize)
        #expect(TextRole.title.baseSize > TextRole.body.baseSize)
        #expect(TextRole.body.baseSize >= TextRole.caption.baseSize)
        #if os(iOS)
        #expect(TextRole.body.baseSize == 17 && TextRole.fine.baseSize == 11)
        #else
        #expect(TextRole.body.baseSize == 13)
        #endif
    }

    @Test func compactDensityIsTheMacsSizesEverywhere() {
        #expect(TextRole.body.size(in: .compact) == 13)
        #expect(TextRole.callout.size(in: .compact) == 12)
        #expect(TextRole.secondary.size(in: .compact) == 11)
        #expect(TextRole.title.size(in: .compact) == 17)
        #expect(TextRole.figureHero.size(in: .compact) == 52)
        #if os(iOS)
        for role in TextRole.allCases { #expect(role.size(in: .compact) >= 11, "\(role)") }
        #endif
        #expect(EnvironmentValues().sharedTextDensity == .standard)
    }

    @Test func textScaleDefaultsToOne() {
        var environment = EnvironmentValues()
        #expect(environment.sharedTextScale == 1)
        environment.sharedTextScale = 1.4
        #expect(environment.sharedTextScale == 1.4)
    }

    @Test func drawingFontIsTheFixedSystemFont() {
        #expect(Font.drawing(size: 8.5, weight: .medium, design: .serif) == Font.system(size: 8.5, weight: .medium, design: .serif))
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

struct ButtonMetricsTests {
    @Test func smallIsAMacSizeOnly() {
        #expect(ButtonMetrics.minHeight(.regular) == Target.minimum)
        #expect(ButtonMetrics.minHeight(.large) == Target.minimum)
        #if os(macOS)
        #expect(ButtonMetrics.minHeight(.small) == 28 && ButtonMetrics.radius(.small) == Radius.small)
        #else
        #expect(ButtonMetrics.minHeight(.small) == Target.minimum && ButtonMetrics.radius(.small) == Radius.card)
        #endif
    }
}

struct ChipTests {
    @Test func customFillsGetReadableInk() {
        for fill in [RGB(0xFFCC33), RGB(0x7FD6CF), RGB(0x1F6F62), RGB(0x5C5EDB), RGB(0x000000), RGB(0xFFFFFF), RGB(0x777777)] {
            let ink = Chip.ink(onLuminance: fill.luminance)
            #expect(ink.contrast(with: fill) >= 4.5, "\(fill)")
        }
    }

    @Test func sizesAreRegularAndLarge() { #expect(Chip.Size.allCases == [.regular, .large]) }

    @Test func tonesMapToRoles() {
        #expect(Chip.Tone.neutral.role == .dim)
        #expect(Chip.Tone.accent.role == .accent)
        #expect(Set(Chip.Tone.allCases.map(\.role)).count == Chip.Tone.allCases.count)
    }
}

struct FilterChipTests {
    @Test func labelRoleFollowsTheState() {
        #expect(FilterChip.ink(isOn: true, look: .solid) == .onAccent)
        #expect(FilterChip.ink(isOn: true, look: .soft) == .accent)
        #expect(FilterChip.ink(isOn: false, look: .solid) == .text)
        #expect(FilterChip.ink(isOn: false, look: .soft, strikesWhenOff: true) == .dim)
        #expect(FilterChip.ink(isOn: true, look: .outlined) == .accent)
        #expect(FilterChip.ink(isOn: false, look: .outlined) == .text)
    }

    /// A soft chip's accent label sits on the accent's mark tint over a field: it must still read.
    @Test func softLabelReadsOnItsTint() {
        for theme in SharedTheme.all {
            for swatch in [theme.dark] + (theme.light.map { [$0] } ?? []) {
                let ground = swatch.accent.blended(over: swatch.card, opacity: SoftTint.mark.opacity)
                #expect(swatch.accent.contrast(with: ground) >= 3, "\(theme.name)")
            }
        }
    }

    @Test func tapAreaIsFortyFourWhereFingersTap() {
        #if os(macOS)
        #expect(FilterChip.height(.regular) == 28 && FilterChip.height(.small) == 22)
        #expect(FilterChip.hitHeight(.small) == 22)
        #else
        #expect(FilterChip.height(.regular) == 32 && FilterChip.hitHeight(.regular) == Target.minimum)
        #endif
    }
}

struct CardDensityTests {
    @Test func compactIsTighterAndRowsPadThemselves() {
        #expect(CardDensity.regular.padding == Space.l && CardDensity.regular.radius == Radius.card)
        #expect(CardDensity.compact.padding == Space.m && CardDensity.compact.radius == Radius.control)
        #expect(CardDensity.rows.padding == 0 && CardDensity.rows.radius == Radius.card)
        #expect(CardDensity.roomy.padding == Space.xl && CardDensity.roomy.radius == Radius.card)
    }
}

struct OverlayStepTests {
    @Test func liftIsTheLightShadow() {
        #expect(ThemeOverlay.lift.opacity == 0.12)
        #expect(ThemeOverlay.lift.opacity < ThemeOverlay.shadow.opacity)
        #expect(ThemeOverlay.allCases.count == 5)
    }
}

struct ChipFigureTests {
    @Test func aNumberIsAFigureAndWordsAreNot() {
        for text in ["$147.40", "-12", "3:05", "1,234", "42%"] { #expect(Chip.isFigure(text), "\(text)") }
        for text in ["Today", "3 left", "PR", "", "—", "$1.2k"] { #expect(!Chip.isFigure(text), "\(text)") }
    }
}

@MainActor
struct CardEdgeTests {
    /// The leading edge is drawn over an outlined theme's 1 pt outline, so all of its width shows.
    @Test func anEdgeCoversTheOutline() throws {
        let edge = Color(red: 0, green: 0, blue: 1)
        let card = Color.clear.frame(width: 80, height: 60)
            .cardSurface(.compact, edge: edge)
            .sharedTheme(.almanac)
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        let data = try #require(image.dataProvider?.data)
        let bytes = try #require(CFDataGetBytePtr(data))
        let row = image.height / 2
        for x in 0..<Int(CardDensity.edgeWidth) {
            let offset = row * image.bytesPerRow + x * image.bitsPerPixel / 8
            let pixel = (0..<4).map { bytes[offset + $0] }
            #expect(pixel.sorted() == [0, 0, 255, 255], "column \(x) is \(pixel), not the edge color")
        }
    }
}

struct TileAndPillTests {
    /// The pill is drawn shorter than a touch target and sits inside one.
    @Test func aCapsuleButtonIsDrawnShortInAFullTapArea() {
        #expect(ButtonMetrics.pillHeight == FilterChip.phoneHeight)
        #expect(ButtonMetrics.drawnHeight(.regular, capsule: true) < ButtonMetrics.minHeight(.regular))
        #expect(ButtonMetrics.minHeight(.regular) == Target.minimum)
        #expect(ButtonMetrics.drawnHeight(.regular, capsule: false) == Target.minimum)
        #expect(PrimaryButtonStyle().capsule == false)
    }

    /// Only Forge sets a pressed accent, so every other pressed primary button draws the accent, as it always has.
    /// One that sets it must keep the label readable on it (the contrast pairs check that).
    @Test func thePressedAccentIsTheAccentUnlessAThemeSetsOne() {
        for theme in SharedTheme.all where theme.name != "Forge" {
            for swatch in [theme.dark] + (theme.light.map { [$0] } ?? []) {
                #expect(swatch.accentPressed == nil && swatch.pressedAccent == swatch.accent, "\(theme.name)")
            }
        }
        #expect(SharedTheme.forge.dark.pressedAccent == RGB(0xDC440A))
        var forge = SharedTheme.forge
        forge.dark.accentPressed = RGB(0xC96236)
        #expect(forge.dark.pressedAccent == RGB(0xC96236))
        #expect(forge.contrastProblems().isEmpty)
        forge.dark.accentPressed = forge.dark.onAccent
        #expect(forge.contrastProblems() == ["Forge dark: onAccent on accentPressed ≥ 4.5 failed at 1.0"])
    }

    @Test func tilesKeepTheirSizes() {
        #expect(IconTile.side == 30)
        #expect(StatTile.minimumScale < 1)
    }
}

struct PillScrubberAndToastTests {
    /// The thumb covers one segment inside the track's inset, and its last position ends at the track's far inset.
    @Test func theThumbCoversOneSegment() {
        let width: CGFloat = 304
        #expect(SegmentedPillMetrics.thumbWidth(count: 4, width: width) == 75)
        #expect(SegmentedPillMetrics.thumbOffset(index: 0, count: 4, width: width) == SegmentedPillMetrics.inset)
        let last = SegmentedPillMetrics.thumbOffset(index: 3, count: 4, width: width) + SegmentedPillMetrics.thumbWidth(count: 4, width: width)
        #expect(last == width - SegmentedPillMetrics.inset)
        #expect(SegmentedPillMetrics.thumbOffset(index: 9, count: 4, width: width) == SegmentedPillMetrics.thumbOffset(index: 3, count: 4, width: width))
        #expect(SegmentedPillMetrics.thumbWidth(count: 0, width: width) == 0)
        #expect(SegmentedPill<Int>.optionCount == 2...12)
    }

    @Test func aScrubberMapsTouchesAndStepsInsideTheBar() {
        #expect(Scrubber<EmptyView>.fraction(x: 50, width: 200) == 0.25)
        #expect(Scrubber<EmptyView>.fraction(x: -10, width: 200) == 0)
        #expect(Scrubber<EmptyView>.fraction(x: 500, width: 200) == 1)
        #expect(Scrubber<EmptyView>.fraction(x: 5, width: 0) == 0)
        #expect(Scrubber<EmptyView>.stepped(0.95, by: 0.1) == 1)
        #expect(Scrubber<EmptyView>.stepped(0.05, by: -0.1) == 0)
        #expect(abs(Scrubber<EmptyView>.stepped(0.5, by: 0.1) - 0.6) < 1e-9)
        #expect(Scrubber<EmptyView>.thumbSize < Scrubber<EmptyView>.draggingThumbSize)
        #expect(Scrubber<EmptyView>.draggingThumbSize < Target.minimum)
    }

    /// The preview centers over the thumb and stays inside the bar at both ends.
    @Test func theScrubberPreviewStaysInsideTheBar() {
        #expect(Scrubber<EmptyView>.previewX(fraction: 0.5, width: 400, previewWidth: 100) == 150)
        #expect(Scrubber<EmptyView>.previewX(fraction: 0, width: 400, previewWidth: 100) == 0)
        #expect(Scrubber<EmptyView>.previewX(fraction: 1, width: 400, previewWidth: 100) == 300)
        #expect(Scrubber<EmptyView>.previewX(fraction: 0.5, width: 80, previewWidth: 100) == 0)
    }

    @Test func aProgressLineIsThinAndShowsAnyProgress() {
        #expect(ProgressLine.thicknessRange == 2...4)
        #expect(ProgressLine.fillWidth(fraction: 0, width: 200, thickness: 2) == 0)
        #expect(ProgressLine.fillWidth(fraction: 0.001, width: 200, thickness: 3) == 3)
        #expect(ProgressLine.fillWidth(fraction: 0.5, width: 200, thickness: 2) == 100)
        #expect(ProgressLine.fillWidth(fraction: 2, width: 200, thickness: 2) == 200)
        #expect(ProgressText.percent(0.424) == "42%")
        #expect(ProgressText.percent(-1) == "0%" && ProgressText.percent(.nan) == "0%")
    }

    @Test func theToastsDividerFitsInsideItsTarget() {
        #expect(UndoToast.dividerHeight < Target.minimum)
    }
}
