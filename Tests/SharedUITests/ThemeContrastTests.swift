import SharedUI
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

    @Test func everyRoleResolves() {
        let s = SharedTheme.midnightSun.dark
        #expect(Set(ColorRole.allCases.map { s[$0] }).count > 10)
        #expect(s[.accent] == RGB(0xFFCC33))
    }
}
