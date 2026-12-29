import SharedUI
import SwiftUI
import Testing

/// Every theme, in every appearance it has, must meet these contrast minimums (WCAG 2). A new theme or a changed
/// value that fails here is not readable enough; fix the value, not the test.
struct ThemeContrastTests {
    static var swatches: [(String, Swatch)] {
        SharedTheme.all.flatMap { theme in [("\(theme.name) dark", theme.dark)] + (theme.light.map { [("\(theme.name) light", $0)] } ?? []) }
    }

    @Test(arguments: swatches.map(\.0))
    func meetsContrastMinimums(_ name: String) throws {
        let swatch = try #require(Self.swatches.first { $0.0 == name }?.1)
        for pair in SharedTheme.contrastPairs {
            let ratio = swatch[pair.fg].contrast(with: swatch[pair.bg])
            #expect(ratio >= pair.minimum, "\(name): \(pair) failed at \(ratio)")
        }
    }

    /// A theme's own colors are drawn on cards (icons, dots, tags), so each must reach 3:1 there unless it is a surface.
    @Test func extrasReadOnACard() {
        for theme in SharedTheme.all {
            for (name, extra) in theme.extras where !extra.isSurface && extra.opacity == 1 {
                if let groundName = extra.on {
                    // Drawn on another extra (a widget plate's ground), the same in both appearances unless it has a light value.
                    guard let ground = theme.extras[groundName] else {
                        Issue.record("\(theme.name): extra \(name) sits on \(groundName), which the theme doesn't have")
                        continue
                    }
                    for scheme in [ColorScheme.dark, .light] {
                        let ratio = extra.rgb(for: scheme).contrast(with: ground.rgb(for: scheme))
                        #expect(ratio >= 3, "\(theme.name): extra \(name) on \(groundName) is \(ratio)")
                    }
                    continue
                }
                let dark = extra.dark.contrast(with: theme.dark.card)
                #expect(dark >= 3, "\(theme.name): extra \(name) on a dark card is \(dark)")
                if let light = theme.light {
                    let ratio = extra.rgb(for: .light).contrast(with: light.card)
                    #expect(ratio >= 3, "\(theme.name): extra \(name) on a light card is \(ratio)")
                }
            }
        }
    }

    /// The check an app runs on a theme it builds at run time is the one above.
    @Test func contrastProblemsNamesWhatFails() {
        for theme in SharedTheme.all { #expect(theme.contrastProblems().isEmpty, "\(theme.contrastProblems())") }
        var bad = SharedTheme.forge
        bad.dark.dim = bad.dark.card
        let problems = bad.contrastProblems()
        #expect(problems.contains("Forge dark: dim on card ≥ 4.5 failed at 1.0"), "\(problems)")
        #expect(problems.allSatisfy { $0.hasPrefix("Forge dark: dim on ") })
    }

    /// A selected row keeps its text: body text stays 4.5:1 on the selection wash over a card; secondary text only 3:1.
    @Test func textReadsOnASelectedCard() {
        func blend(_ top: RGB, over bottom: RGB, _ alpha: Double) -> RGB {
            func mix(_ a: Double, _ b: Double) -> UInt32 { UInt32(((a * alpha + b * (1 - alpha)) * 255).rounded()) }
            return RGB(mix(top.red, bottom.red) << 16 | mix(top.green, bottom.green) << 8 | mix(top.blue, bottom.blue))
        }
        for (name, swatch) in Self.swatches {
            let ground = blend(swatch.accent, over: swatch.card, ThemeOverlay.selection.opacity)
            #expect(swatch.text.contrast(with: ground) >= 4.5, "\(name): text on a selected card is \(swatch.text.contrast(with: ground))")
            #expect(swatch.dim.contrast(with: ground) >= 3, "\(name): dim on a selected card is \(swatch.dim.contrast(with: ground))")
        }
    }

    @Test func overlaysAreSeeThrough() {
        #expect(ThemeOverlay.allCases.allSatisfy { $0.opacity > 0 && $0.opacity < 0.5 })
        #expect(ThemeOverlay.scrimColor == Color.black.opacity(0.35))
        #expect(SharedTheme.forge.color(.shadow) == ThemeOverlay.shadowColor)
        #expect(SharedTheme.forge.color(.selection) == SharedTheme.forge.color(.accent).opacity(0.18))
    }

    @Test func extrasCanBeSeeThrough() {
        var theme = SharedTheme.forge
        theme.extras["wash"] = .init(dark: RGB(0xFFCC33), opacity: 0.3)
        var environment = EnvironmentValues()
        environment.sharedTheme = theme
        #expect(ThemeExtra("wash").resolve(in: environment) == RGB(0xFFCC33).color.opacity(0.3))
        #expect(theme.color(extra: "wash") == RGB(0xFFCC33).color.opacity(0.3))
        #expect(SharedTheme.Extra(dark: RGB(0)).opacity == 1)
    }

    @Test func surfacesGetLighterInDarkMode() {
        // The screen ground sits below cards, and cards < fields < raised < lines. The bars may go either way:
        // Ledger's sidebar sits darker than its content, Hecate's lighter (cards never sit on it); a bar above the
        // cards still reads text at 7:1 and dim at 4.5:1.
        for theme in SharedTheme.all {
            let d = theme.dark
            let order = [d.card, d.field, d.raised, d.line].map(\.luminance)
            #expect(order == order.sorted(), "\(theme.name): surfaces should go card < field < raised < line")
            #expect(d.background.luminance < d.card.luminance, "\(theme.name): background sits below card")
            if d.bar.luminance >= d.card.luminance {
                #expect(d.text.contrast(with: d.bar) >= 7 && d.dim.contrast(with: d.bar) >= 4.5, "\(theme.name): text on a light bar")
            }
        }
    }

    @Test func themeNamesAreUnique() {
        #expect(Set(SharedTheme.all.map(\.name)).count == SharedTheme.all.count)
    }
}

struct RGBTests {
    @Test func inkIsBlackOrWhiteAndReads() {
        for fill in [RGB(0xFFCC33), RGB(0x1F6F62), RGB(0x5C5EDB), RGB(0x000000), RGB(0xFFFFFF), RGB(0x777777), RGB(0xD70015)] {
            #expect(fill.ink.contrast(with: fill) >= 4.5, "\(fill)")
        }
        #expect(RGB(0xD70015).ink == RGB(0xFFFFFF))
    }

    @Test func blendingMixesTowardTheGround() {
        let (top, ground) = (RGB(0xFF0000), RGB(0x0000FF))
        #expect(top.blended(over: ground, opacity: 1) == top)
        #expect(top.blended(over: ground, opacity: 0) == ground)
        #expect(top.blended(over: ground, opacity: 0.5) == RGB(0x800080))
    }

    @Test func contrastMatchesKnownValues() {
        #expect(abs(RGB(0x000000).contrast(with: RGB(0xFFFFFF)) - 21) < 0.01)
        #expect(abs(RGB(0x777777).contrast(with: RGB(0xFFFFFF)) - 4.48) < 0.01)
        #expect(RGB(0x123456).contrast(with: RGB(0x123456)) == 1)
    }

    @Test func readsStoredHexText() {
        #expect(RGB(hex: "#1F6F62") == RGB(0x1F6F62))
        #expect(RGB(hex: " 1f6f62\n") == RGB(0x1F6F62))
        #expect(RGB(hex: "#2a8") == RGB(0x22AA88))
        for bad in ["", "#", "red", "#12345", "#1234567", "#12345G", "+12345"] { #expect(RGB(hex: bad) == nil, "\(bad)") }
        #expect(RGB(0x336699).color == Color(.sRGB, red: 0.2, green: 0.4, blue: 0.6, opacity: 1))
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
        // Grimoire is its Juice pick, Quiet Studio (5 Dec 2026), as drawn but for dark raised.
        #expect(SharedTheme.grimoire.dark.line == RGB(0x262C38))
        #expect(SharedTheme.grimoire.light?.bar == RGB(0xECEDF0))
        #expect(SharedTheme.grimoire.dark.accent == RGB(0x5FA8FF))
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
        #expect(hex(SharedTheme.forge.color(.accent)) == RGB(0xFF4B0C))
        #expect(hex(SharedTheme.omen.color(extra: "aqua")) == RGB(0x7FD6CF))
        #expect(hex(SharedTheme.omen.color(extra: "no such color")) == RGB(0xFF00FF))
    }

    /// A system theme leaves grounds and labels to the platform and keeps its accent and status roles as values, so
    /// those are what the contrast tests above hold to the minimums (against the system's standard grounds).
    @Test func systemThemesLeaveGroundsAndLabelsToThePlatform() {
        for theme in [SharedTheme.sprig, .tend, .haunt, .lore] {
            #expect(theme.usesSystemColors && !theme.isDarkOnly, "\(theme.name)")
            #expect(theme.systemRoles == SharedTheme.platformRoles)
            #expect(theme.systemRoles.isDisjoint(with: [.accent, .accentBright, .onAccent, .done, .danger, .warning, .info, .record]))
        }
        #expect(!SharedTheme.forge.usesSystemColors)
        #expect(SharedTheme.sprig.dark.accent == RGB(0x6AA89A))
        #expect(SharedTheme.tend.light?.accent == RGB(0x226B44))
        #expect(SharedTheme.haunt.light?.accent == RGB(0x5759D6))
        // Lore is exactly what `system(name:dark:light:)` makes from its plate's vermilion, so its bump draws the same.
        let lore = SharedTheme.system(name: "Lore", dark: .init(RGB(0xE08A62), on: RGB(0x2A1518)),
                                      light: .init(RGB(0xA8492A), on: RGB(0xFFFFFF)))
        #expect(SharedTheme.lore.dark == lore.dark && SharedTheme.lore.light == lore.light)
        #expect(SharedTheme.lore.extras.isEmpty)
        let made = SharedTheme.system(name: "x", dark: .init(RGB(0x8E90F5), on: RGB(0x0F1030)), light: .init(RGB(0x5C5EDB), on: RGB(0xFFFFFF)))
        #expect(made.dark.accentBright == made.dark.accent, "bright defaults to the accent")
        #expect(made.light?.onAccent == RGB(0xFFFFFF))
    }

    /// A platform role of a system theme is the platform's color, not the swatch's stand-in; an accent is the value.
    @Test func systemThemeColorsComeFromThePlatform() {
        let environment = EnvironmentValues()
        var system = environment
        system.sharedTheme = .sprig
        system.colorScheme = .dark
        var fixed = environment
        fixed.sharedTheme = .forge
        #expect(ThemeColor.text.resolve(in: system) == Color.primary)
        #expect(ThemeColor.dim.resolve(in: system) == Color.secondary)
        #expect(SharedTheme.sprig.color(.text) == Color.primary)
        #expect(ThemeColor.text.resolve(in: fixed) != Color.primary)
        #expect(ThemeColor.accent.resolve(in: system) == RGB(0x6AA89A).color)
    }

    @Test func widgetPlatesShareTheirNames() {
        for theme in [SharedTheme.forge, .coinbox, .ledger, .almanac, .omen, .sprig, .practice, .stacks, .haunt, .daily] {
            #expect(theme.extras["plateInk"]?.isSurface == true, "\(theme.name)")
            for name in ["brass", "bone"] { #expect(theme.extras[name] != nil, "\(theme.name) \(name)") }
        }
        #expect(SharedTheme.forge.extra("ember", for: .dark) == RGB(0xCF6F45))
        #expect(SharedTheme.ledger.extra("sage", for: .light) == RGB(0x6AA89A))
        #expect(SharedTheme.coinbox.extras["brass"]?.on == "plateInk")
        #expect(SharedTheme.sprig.extra("plateInk", for: .light) == RGB(0x0F2321))
        #expect(SharedTheme.sprig.extra("ember", for: .dark) == RGB(0xCF6F45))
        #expect(SharedTheme.practice.extra("moon", for: .dark) == RGB(0x8FB3D9))
        #expect(SharedTheme.haunt.extra("moon", for: .light) == RGB(0x8FB3D9))
        #expect(SharedTheme.stacks.extra("plateInk", for: .dark) == RGB(0x33290F))
    }

    /// Daily is Midnight Sun's grounds and roles with the air plate (the bronze tile and lavender, its second colour).
    @Test func dailyIsMidnightSunWithTheAirPlate() {
        let daily = SharedTheme.daily
        for role in ColorRole.allCases {
            #expect(daily.dark[role] == SharedTheme.midnightSun.dark[role], "dark \(role)")
            #expect(daily.light?[role] == SharedTheme.midnightSun.light?[role], "light \(role)")
        }
        #expect(daily.extras["plateInk"]?.isSurface == true)
        #expect(daily.extra("plateInk", for: .light) == RGB(0x33290F))
        #expect(daily.extra("lavender", for: .dark) == RGB(0xB8B4D8))
        #expect(daily.extra("lavender", for: .dark) == SharedTheme.omen.extra("moonsilver", for: .dark))
        for name in ["brass", "bone", "ember", "plateMuted", "lavender"] {
            #expect(daily.extras[name]?.on == "plateInk", "\(name)")
            #expect(daily.extra(name, for: .dark) != nil, "\(name)")
        }
    }

    /// Stacks Night is for late reading: every ground, line and text level is warm (red ≥ green ≥ blue), none blue.
    @Test func stacksNightStaysWarm() {
        let night = SharedTheme.stacks.dark
        for role in [ColorRole.background, .bar, .card, .field, .raised, .line, .text, .dim, .faint, .accent] {
            let c = night[role]
            #expect(c.red >= c.green && c.green >= c.blue, "\(role) is not warm")
        }
    }

    /// The title stamped on a Stacks cover reads as text on every bookcloth.
    @Test func stacksStampReadsOnEveryCloth() throws {
        let ink = try #require(SharedTheme.stacks.extra("stampInk", for: .dark))
        #expect(SharedTheme.stacksCloths.count == 6)
        for name in SharedTheme.stacksCloths {
            let cloth = try #require(SharedTheme.stacks.extra(name, for: .dark), "\(name)")
            #expect(SharedTheme.stacks.extras[name]?.isSurface == true)
            #expect(ink.contrast(with: cloth) >= 4.5, "\(name)")
        }
        #expect(SharedTheme.stacks.titleDesign == .serif)
    }

    /// Haunt's sun is two colors: a text one that darkens in light, and a fill that stays yellow there.
    @Test func hauntSunFillStaysYellowInLight() throws {
        let light = try #require(SharedTheme.haunt.light)
        let text = try #require(SharedTheme.haunt.extra("sun", for: .light))
        let fill = try #require(SharedTheme.haunt.extra("sunFill", for: .light))
        #expect(text.contrast(with: light.card) >= 4.5)
        #expect(fill.red > 0.85 && fill.green > 0.6 && fill.blue < 0.3, "yellow, not amber-brown")
        #expect(fill.ink == RGB(0x000000) && fill.ink.contrast(with: fill) >= 4.5, "a label on the fill is black")
        #expect(SharedTheme.haunt.extra("sunFill", for: .dark) == SharedTheme.haunt.extra("sun", for: .dark))
        #expect(SharedTheme.haunt.extras.keys.filter { $0.hasPrefix("cuisine") }.count == 7)
    }

    /// A system theme's light warning is an orange, not iOS's red-orange, and still reads on both light grounds.
    @Test func systemLightWarningIsOrange() throws {
        for theme in [SharedTheme.sprig, .tend, .haunt] {
            let light = try #require(theme.light)
            // Tend's Juice pick sets its own status colors (A34E00 is its orange); the others keep the system's.
            if theme != .tend { #expect(light.warning == RGB(0xB45100)) }
            #expect(light.warning.contrast(with: light.card) >= 4.5 && light.warning.contrast(with: light.background) >= 4.5)
            // Further from danger's red than the old #C93400 was: more green in it, less red.
            #expect(light.warning.green > RGB(0xC93400).green && light.warning.red < RGB(0xC93400).red)
            if theme != .tend { #expect(theme.dark.warning == RGB(0xFF9F0A), "dark is unchanged") }
        }
    }

    /// A role's text on its own soft fill over a card stays readable at every strength: a callout's title, a mark.
    @Test func rolesReadOnTheirSoftTints() {
        #expect(SoftTint.allCases.map(\.opacity) == [0.12, 0.16, 0.18, 0.35])
        #expect(SoftTint.mark.opacity == ThemeOverlay.selection.opacity)
        #expect(ThemeColor.warning.soft() == ThemeColor.warning.soft(.callout))
        #expect(ThemeColor.warning.soft().tint == .callout && ThemeColor.done.soft(.mark).role == .done)
        for (name, swatch) in ThemeContrastTests.swatches {
            for role in [ColorRole.accent, .done, .danger, .warning, .info, .record] {
                let ground = swatch[role].blended(over: swatch.card, opacity: SoftTint.mark.opacity)
                #expect(swatch[role].contrast(with: ground) >= 3, "\(name): \(role) on its mark tint is \(swatch[role].contrast(with: ground))")
                #expect(swatch.text.contrast(with: ground) >= 4.5, "\(name): text on a \(role) mark tint")
            }
        }
    }

    @Test func almanacTitlesAreCaslonWithBaskervilleUntilItIsBundled() throws {
        let face = try #require(SharedTheme.almanac.titleFace)
        #expect(face.name(bold: false) { _ in true } == "LibreCaslonDisplay-Regular")
        #expect(face.name(bold: true) { _ in true } == "LibreCaslonDisplay-Regular")
        #expect(face.name(bold: false) { _ in false } == "Baskerville")
        #expect(face.name(bold: true) { _ in false } == "Baskerville-SemiBold")
        #expect(SharedTheme.ledger.titleFace == nil)
    }

    /// SharedUI carries Libre Caslon Display, so Almanac's titles draw it with nothing added to the app.
    @Test func caslonIsCarriedAndRegistersItself() throws {
        #expect(Set(FontRegistry.bundledFontURLs.map(\.lastPathComponent))
            == ["LibreCaslonDisplay-Regular.ttf", "PlusJakartaSans-SemiBold.ttf", "PlusJakartaSans-Bold.ttf"])
        #expect(FontRegistry.isRegistered("LibreCaslonDisplay-Regular"))
        let face = try #require(SharedTheme.almanac.titleFace)
        #expect(face.name(bold: false) == "LibreCaslonDisplay-Regular")
        #expect(!FontRegistry.isRegistered("No-Such-Font-Regular"))
    }

    @Test func jakartaIsCarriedForGrimoiresTitles() throws {
        #expect(FontRegistry.isRegistered("PlusJakartaSans-SemiBold"))
        #expect(FontRegistry.isRegistered("PlusJakartaSans-Bold"))
        let face = try #require(SharedTheme.grimoire.titleFace)
        #expect(face.name(bold: false) == "PlusJakartaSans-SemiBold" && face.name(bold: true) == "PlusJakartaSans-Bold")
    }

    @Test func semiboldTitlesTakeTheSemiboldFaceWhenThereIsOne() throws {
        let face = try #require(SharedTheme.grimoire.titleFace)
        #expect(face.name(weight: .semibold) { _ in true } == "PlusJakartaSans-SemiBold")
        #expect(face.name(weight: .bold) { _ in true } == "PlusJakartaSans-Bold")
        #expect(face.name(weight: .semibold) { _ in false } == "HelveticaNeue-Medium")
        let two = SharedTheme.TitleFace(regular: "Any-Regular", bold: "Any-Bold")
        #expect(two.name(weight: .semibold) { _ in true } == "Any-Bold")
        #expect(two.name(weight: .regular) { _ in true } == "Any-Regular")
    }

    @Test func aFaceWithNoFallbackIsDrawnAsNamed() {
        let face = SharedTheme.TitleFace(regular: "Any-Regular", bold: "Any-Bold")
        #expect(face.name(bold: true) { _ in false } == "Any-Bold")
    }

    @Test func fontRegistryKnowsSystemFontsFromMissingOnes() {
        #expect(FontRegistry.isRegistered("Baskerville"))
        #expect(!FontRegistry.isRegistered("NoSuchFace-Regular"))
    }

    @Test func almanacIsIvoryInLightAndUnchangedInDark() {
        let theme = SharedTheme.almanac
        #expect(theme.dark.accent == RGB(0xC2A453) && theme.dark.background == RGB(0x0B0A08))
        #expect(theme.light?.background == RGB(0xFAF9F6) && theme.light?.card == RGB(0xFFFFFF))
        // The mockup's vermilion is a fill, not text: black ink reads on it, and it is the gold in dark.
        let fill = try? #require(theme.extra("accentFill", for: .light))
        #expect(fill == RGB(0xE04B31))
        #expect((fill?.contrast(with: fill?.ink ?? RGB(0xFFFFFF)) ?? 0) >= 4.5)
        #expect(theme.extra("accentFill", for: .dark) == theme.dark.accent)
    }

    /// Lantern is its Juice pick as drawn (scheme B), but for the four values the contrast tests moved.
    @Test func lanternIsItsJuicePick() throws {
        let dark = SharedTheme.lantern.dark, light = try #require(SharedTheme.lantern.light)
        #expect(dark.background == RGB(0x0B090D) && dark.card == RGB(0x17131B) && dark.line == RGB(0x2C2634))
        #expect(dark.accent == RGB(0xC9AE90) && dark.onAccent == RGB(0x141018) && dark.raised == RGB(0x2A2431))
        #expect(light.background == RGB(0xF4F1EC) && light.card == RGB(0xFFFFFF) && light.text == RGB(0x1B1720))
        #expect(light.accent == RGB(0x84613C) && light.accentBright == RGB(0x8F6C49) && light.warning == RGB(0xAC500A))
        #expect(SharedTheme.lantern.extras.isEmpty && !SharedTheme.lantern.usesSystemColors)
    }

    @Test func theOutlinedThemesAreTheseAndOnlyForgesAreGlass() {
        #expect(SharedTheme.almanac.cardStyle(for: .light) == .outlined)
        #expect(SharedTheme.almanac.cardStyle(for: .dark) == .flat)
        #expect(SharedTheme.grimoire.cardStyle(for: .light) == .outlined && SharedTheme.grimoire.cardStyle(for: .dark) == .outlined)
        #expect(SharedTheme.ledger.cardStyle(for: .dark) == .outlined)
        #expect(SharedTheme.cauldron.cardStyle(for: .dark) == .outlined)
        #expect(SharedTheme.hecate.cardStyle(for: .dark) == .outlined && SharedTheme.hecate.cardStyle(for: .light) == .outlined)
        #expect(SharedTheme.lantern.cardStyle(for: .dark) == .outlined && SharedTheme.lantern.cardStyle(for: .light) == .outlined)
        #expect(SharedTheme.forge.cardStyle(for: .dark) == .glass && SharedTheme.forge.cardStyle(for: .light) == .glass)
        for theme in SharedTheme.all where !["Almanac", "Forge", "Grimoire", "Ledger", "Cauldron", "Hecate", "Lantern"].contains(theme.name) {
            #expect(theme.cardStyle(for: .light) == .flat && theme.cardStyle(for: .dark) == .flat, "\(theme.name)")
            #expect(theme.glass == nil && theme.ambient == nil, "\(theme.name)")
        }
        var darkOnly = SharedTheme.coinbox
        darkOnly.lightCardStyle = .outlined
        #expect(darkOnly.cardStyle(for: .light) == .flat)
        #expect(SharedTheme.CardStyle.flat.borderWidth == 0 && SharedTheme.CardStyle.outlined.borderWidth == 1)
        #expect(SharedTheme.CardStyle.glass.borderWidth == 1 && SharedTheme.CardStyle.glass.shadow.opacity == 0)
    }

    @Test func everyRoleResolves() {
        let s = SharedTheme.midnightSun.dark
        #expect(Set(ColorRole.allCases.map { s[$0] }).count > 10)
        #expect(s[.accent] == RGB(0xFFCC33))
    }
}

struct SegmentedPillContrastTests {
    /// The chosen label is text on the accent's mark tint over the field; the others are dim on the field (a pair
    /// `contrastPairs` already holds). An accent label on the tint would miss 4.5:1 in several light themes.
    @Test func thePillsLabelsRead() {
        for (name, swatch) in ThemeContrastTests.swatches {
            let thumb = swatch.accent.blended(over: swatch.field, opacity: SoftTint.mark.opacity)
            #expect(swatch.text.contrast(with: thumb) >= 4.5, "\(name): text on the pill's thumb is \(swatch.text.contrast(with: thumb))")
            #expect(swatch.dim.contrast(with: swatch.field) >= 4.5, "\(name): dim on the pill's track")
            // The thumb's outline tells it from the track in every theme.
            #expect(swatch.accent.contrast(with: swatch.field) >= 3, "\(name): the thumb's outline on the track")
        }
    }

    /// The toast's label and the scrubber preview's text are text on the raised color.
    @Test func theToastReads() {
        for (name, swatch) in ThemeContrastTests.swatches {
            #expect(swatch.text.contrast(with: swatch.raised) >= 4.5, "\(name): text on raised")
        }
    }
}

struct TintedFilterChipTests {
    static let topics = ["topicTech", "topicIdeas", "topicLife", "topicMaking", "topicOther"]

    /// Sprig's topic chips (Juice direction A): on, the label is black or white on the group's solid color; off, the
    /// group's color on its own tint over every ground a filter bar sits on. Both read at 4.5:1, and the groups tell
    /// apart from the card at 3:1 as a chip's fill.
    @Test func sprigsTopicChipsRead() throws {
        for scheme in [ColorScheme.dark, .light] {
            let theme = SharedTheme.sprig, swatch = theme.swatch(for: scheme)
            for name in Self.topics {
                let fill = try #require(theme.extra(name, for: scheme), "\(name) is missing")
                let ink = FilterChip.filledInk(on: fill, in: swatch)
                #expect(ink.contrast(with: fill) >= 4.5, "\(name) \(scheme): on label \(ink.contrast(with: fill))")
                #expect(fill.contrast(with: swatch.card) >= 3, "\(name) \(scheme): the solid chip on a card")
                let soft = swatch.softInk(fill, tint: .chip, over: [.background, .bar, .card, .field])
                for ground in [ColorRole.background, .bar, .card, .field] {
                    let tint = fill.blended(over: swatch[ground], opacity: SoftTint.chip.opacity)
                    #expect(soft.contrast(with: tint) >= 4.5, "\(name) \(scheme): off label over \(ground)")
                }
            }
        }
    }

    /// The four groups are four colors: no two are the same.
    @Test func theGroupsDiffer() {
        for scheme in [ColorScheme.dark, .light] {
            let colors = Self.topics.compactMap { SharedTheme.sprig.extra($0, for: scheme) }
            #expect(Set(colors).count == Self.topics.count)
        }
    }
}

struct CauldronReasonTests {
    /// Each reason tag reads as a soft chip on a card and on the screen, and the six are six colors.
    @Test func theReasonTagsRead() throws {
        let theme = SharedTheme.cauldron, swatch = theme.dark
        var seen = Set<RGB>()
        for n in 1...6 {
            let color = try #require(theme.extra("reason\(n)", for: .dark))
            seen.insert(color)
            let ink = swatch.softInk(color)
            for ground in [ColorRole.card, .background] {
                let tint = color.blended(over: swatch[ground], opacity: SoftTint.chip.opacity)
                #expect(ink.contrast(with: tint) >= 4.5, "reason\(n) on \(ground)")
            }
            #expect(ink == color, "reason\(n) reads as drawn, with no nudge")
        }
        #expect(seen.count == 6)
    }
}
