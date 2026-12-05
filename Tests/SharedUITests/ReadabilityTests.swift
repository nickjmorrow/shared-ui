import SwiftUI
import Testing
@testable import SharedUI

/// Text on a role's own soft tint, and the theme drawn where no root reaches. Both were wrong before 0.5.8: a soft
/// chip's caption missed 4.5:1 in 14 of 26 appearances, and a widget's container background drew magenta.
struct ReadabilityTests {
    /// A regular `Chip` is caption text, so its label needs 4.5:1 on its 16% tint, on a card or the screen ground.
    @Test func softChipTextReads() {
        for (name, swatch) in ThemeContrastTests.swatches {
            for tone in Chip.Tone.allCases {
                let color = swatch[tone.role]
                let ink = swatch.softInk(color)
                for ground in [ColorRole.card, .background] {
                    let tint = color.blended(over: swatch[ground], opacity: SoftTint.chip.opacity)
                    #expect(ink.contrast(with: tint) >= 4.5, "\(name): \(tone) chip on \(ground) is \(ink.contrast(with: tint))")
                }
            }
        }
    }

    /// Where a tone already reads, the chip draws the tone itself: no theme's dark chips change.
    @Test func aReadableToneIsLeftAlone() {
        for (name, swatch) in ThemeContrastTests.swatches {
            for tone in Chip.Tone.allCases {
                let color = swatch[tone.role]
                let reads = [ColorRole.card, .background].allSatisfy {
                    color.contrast(with: color.blended(over: swatch[$0], opacity: SoftTint.chip.opacity)) >= 4.5
                }
                if reads { #expect(swatch.softInk(color) == color, "\(name): \(tone) changed though it read") }
            }
        }
        #expect(SharedTheme.forge.dark.softInk(SharedTheme.forge.dark.accent) == SharedTheme.forge.dark.accent)
    }

    /// An on `FilterChip` in the soft or outlined look: subheadline accent text on the accent's 18% tint, on whatever
    /// the chip row sits on.
    @Test func softFilterChipTextReads() {
        let grounds: [ColorRole] = [.background, .bar, .card, .field]
        for (name, swatch) in ThemeContrastTests.swatches {
            let ink = swatch.softInk(swatch.accent, tint: .mark, over: grounds)
            for ground in grounds {
                let tint = swatch.accent.blended(over: swatch[ground], opacity: SoftTint.mark.opacity)
                #expect(ink.contrast(with: tint) >= 4.5, "\(name): on filter chip over \(ground) is \(ink.contrast(with: tint))")
            }
        }
    }

    /// A stored color in a soft chip is held to the same bar: a pale label color darkens on a light card.
    @Test func aStoredColorChipReads() throws {
        let light = try #require(SharedTheme.almanac.light)
        let banana = try #require(RGB(hex: "#F6BF26"))
        let ink = light.softInk(banana)
        #expect(ink != banana)
        #expect(ink.contrast(with: banana.blended(over: light.card, opacity: SoftTint.chip.opacity)) >= 4.5)
    }

    @Test func readableStepsTowardTheInk() {
        let white = RGB(0xFFFFFF), black = RGB(0x000000)
        #expect(black.readable(on: white, toward: black) == black)
        let grey = RGB(0x999999).readable(on: white, toward: black)
        #expect(grey.contrast(with: white) >= 4.5 && grey.luminance < RGB(0x999999).luminance)
        #expect(white.readable(on: white, toward: white) == white)
    }

    @Test func readsHexWithAlpha() {
        #expect(RGB(hex: "#1F6F62CC") == RGB(0x1F6F62))
        #expect(RGB(hex: "1f6f62ff") == RGB(0x1F6F62))
        #expect(RGB(hex: "#2a8c") == RGB(0x22AA88))
        for bad in ["#12345", "#1234567", "#123456789", "#1F6F62GG"] { #expect(RGB(hex: bad) == nil, "\(bad)") }
    }

    @Test func resolvedColorsRoundTrip() {
        let rgb = RGB(0x1F6F62)
        #expect(RGB(resolved: rgb.color.resolve(in: EnvironmentValues())) == rgb)
    }
}

/// `SharedTheme.appDefault` is process-wide, so these run one at a time and put it back.
@Suite(.serialized) struct AppDefaultThemeTests {
    @Test func theEnvironmentFallsBackToTheAppsTheme() {
        #expect(EnvironmentValues().sharedTheme == .midnightSun)
        SharedTheme.appDefault = .sprig
        defer { SharedTheme.appDefault = .midnightSun }
        #expect(EnvironmentValues().sharedTheme == .sprig)
        var set = EnvironmentValues()
        set.sharedTheme = .forge
        #expect(set.sharedTheme == .forge)
    }

    /// The bug Sprig and Stacks shipped: a widget's container background is drawn apart from the view, so the plate
    /// extra was looked up in Midnight Sun and drew magenta.
    @Test func anExtraOutsideTheRootComesFromTheAppsTheme() {
        let plate = ThemeExtra("plateInk")
        let unthemed = EnvironmentValues()
        let magenta = RGB(0xFF00FF).color.resolve(in: unthemed)
        #expect(SharedTheme.midnightSun.extras["plateInk"] == nil)
        #expect(plate.resolve(in: unthemed).resolve(in: unthemed) == magenta)
        SharedTheme.appDefault = .sprig
        defer { SharedTheme.appDefault = .midnightSun }
        #expect(plate.resolve(in: unthemed).resolve(in: unthemed) == SharedTheme.sprig.color(extra: "plateInk").resolve(in: unthemed))
        #expect(plate.resolve(in: unthemed).resolve(in: unthemed) != magenta)
    }
}
