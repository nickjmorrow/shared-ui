import SharedUI
import SwiftUI
import Testing

/// Every theme, in every appearance it has, must meet these contrast minimums (WCAG 2). A new theme or a changed
/// value that fails here is not readable enough; fix the value, not the test.
struct ThemeContrastTests {
    struct Pair: CustomStringConvertible {
        let fg: ColorRole, bg: ColorRole, minimum: Double
        var description: String { "\(fg) on \(bg) ≥ \(minimum)" }
    }

    static let pairs: [Pair] = [
        Pair(fg: .text, bg: .background, minimum: 7),
        Pair(fg: .text, bg: .card, minimum: 7),
        Pair(fg: .text, bg: .raised, minimum: 4.5),
        Pair(fg: .dim, bg: .background, minimum: 4.5),
        Pair(fg: .dim, bg: .card, minimum: 4.5),
        Pair(fg: .dim, bg: .field, minimum: 4.5),
        Pair(fg: .faint, bg: .card, minimum: 3),
        Pair(fg: .accent, bg: .card, minimum: 4.5),
        Pair(fg: .accent, bg: .field, minimum: 4.5),
        Pair(fg: .onAccent, bg: .accent, minimum: 4.5),
        Pair(fg: .onAccent, bg: .accentBright, minimum: 4.5),
        Pair(fg: .done, bg: .card, minimum: 4.5),
        Pair(fg: .danger, bg: .card, minimum: 4.5),
        Pair(fg: .warning, bg: .card, minimum: 4.5),
        Pair(fg: .warning, bg: .background, minimum: 4.5),
        Pair(fg: .info, bg: .card, minimum: 4.5),
        Pair(fg: .record, bg: .card, minimum: 4.5),
    ]

    static var swatches: [(String, Swatch)] {
        SharedTheme.all.flatMap { theme in [("\(theme.name) dark", theme.dark)] + (theme.light.map { [("\(theme.name) light", $0)] } ?? []) }
    }

    @Test(arguments: swatches.map(\.0))
    func meetsContrastMinimums(_ name: String) throws {
        let swatch = try #require(Self.swatches.first { $0.0 == name }?.1)
        for pair in Self.pairs {
            let ratio = swatch[pair.fg].contrast(with: swatch[pair.bg])
            #expect(ratio >= pair.minimum, "\(name): \(pair) failed at \(ratio)")
        }
    }

    /// A theme's own colors are drawn on cards (icons, dots, tags), so each must reach 3:1 there unless it is a surface.
    @Test func extrasReadOnACard() {
        for theme in SharedTheme.all {
            for (name, extra) in theme.extras where !extra.isSurface {
                let dark = extra.dark.contrast(with: theme.dark.card)
                #expect(dark >= 3, "\(theme.name): extra \(name) on a dark card is \(dark)")
                if let light = theme.light {
                    let ratio = extra.rgb(for: .light).contrast(with: light.card)
                    #expect(ratio >= 3, "\(theme.name): extra \(name) on a light card is \(ratio)")
                }
            }
        }
    }

    @Test func surfacesGetLighterInDarkMode() {
        // The screen ground and the bars may go either way (Ledger's sidebar sits darker than its content);
        // both sit below cards, and cards < fields < raised < lines.
        for theme in SharedTheme.all {
            let d = theme.dark
            let order = [d.card, d.field, d.raised, d.line].map(\.luminance)
            #expect(order == order.sorted(), "\(theme.name): surfaces should go card < field < raised < line")
            #expect(max(d.background.luminance, d.bar.luminance) < d.card.luminance, "\(theme.name): background and bar sit below card")
        }
    }

    @Test func themeNamesAreUnique() {
        #expect(Set(SharedTheme.all.map(\.name)).count == SharedTheme.all.count)
    }
}

struct RGBTests {
    @Test func contrastMatchesKnownValues() {
        #expect(abs(RGB(0x000000).contrast(with: RGB(0xFFFFFF)) - 21) < 0.01)
        #expect(abs(RGB(0x777777).contrast(with: RGB(0xFFFFFF)) - 4.48) < 0.01)
        #expect(RGB(0x123456).contrast(with: RGB(0x123456)) == 1)
    }

    @Test func dropsBitsAboveTwentyFour() {
        #expect(RGB(0xFF00_0000).hex == 0)
        #expect(RGB(0x0B1120).description == "#0b1120")
    }
}

struct SharedThemeTests {
    @Test func darkOnlyThemesAnswerDarkForLight() {
        #expect(SharedTheme.forge.isDarkOnly)
        #expect(SharedTheme.forge.swatch(for: .light) == SharedTheme.forge.dark)
        #expect(!SharedTheme.midnightSun.isDarkOnly)
        #expect(SharedTheme.midnightSun.swatch(for: .light) == SharedTheme.midnightSun.light)
    }

    @Test func extrasResolveByNameAndAppearance() {
        #expect(SharedTheme.practice.extra("coral", for: .dark) == RGB(0xE39A7C))
        #expect(SharedTheme.practice.extra("coral", for: .light) == RGB(0x9C4A26))
        #expect(SharedTheme.omen.extra("aqua", for: .light) == RGB(0x7FD6CF), "a dark-only theme answers dark")
        #expect(SharedTheme.omen.extra("no such color", for: .dark) == nil)
    }

    /// The app themes carry the apps' own values, so adopting one changes nothing on screen.
    @Test func appThemesKeepTheAppsValues() {
        #expect(SharedTheme.grimoire.dark.line == RGB(0x22304F))
        #expect(SharedTheme.grimoire.light?.bar == RGB(0xFFFFFF))
        #expect(SharedTheme.grimoire.dark.accent == SharedTheme.midnightSun.dark.accent)
        #expect(SharedTheme.practice.dark.accent == RGB(0xA592F2))
        #expect(SharedTheme.almanac.dark.accent == RGB(0xC2A453))
        #expect(SharedTheme.cauldron.dark.background == RGB(0x190909))
        #expect(SharedTheme.stacks.dark.background == RGB(0x0F0A07))
        #expect(SharedTheme.stacks.light?.background == RGB(0xF6F1E7))
        #expect(SharedTheme.sprig.light?.accent == RGB(0x1F6F62))
    }

    /// Dark-only themes only: resolving an appearance-following color needs a running app, which a test isn't.
    @Test func plainColorsCarryTheThemesValues() {
        let environment = EnvironmentValues()
        func hex(_ color: Color) -> RGB {
            let c = color.resolve(in: environment)
            func byte(_ v: Float) -> UInt32 { UInt32((max(0, min(1, v)) * 255).rounded()) }
            return RGB(byte(c.red) << 16 | byte(c.green) << 8 | byte(c.blue))
        }
        #expect(hex(SharedTheme.forge.color(.accent)) == RGB(0xE8794A))
        #expect(hex(SharedTheme.omen.color(extra: "aqua")) == RGB(0x7FD6CF))
        #expect(hex(SharedTheme.omen.color(extra: "no such color")) == RGB(0xFF00FF))
    }

    @Test func everyRoleResolves() {
        let s = SharedTheme.midnightSun.dark
        #expect(Set(ColorRole.allCases.map { s[$0] }).count > 10)
        #expect(s[.accent] == RGB(0xFFCC33))
    }
}
