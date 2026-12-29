import SwiftUI
import Testing
@testable import SharedUI

/// Forge's Studio Glass: a see-through card must read as well as the opaque card it stands for, wherever on the
/// screen's ground it sits, including under the glow. Checked in the looks an app's screens are drawn in: only the
/// standard one, since winter is for icons and widgets.
struct GlassTests {
    /// Forge as each look draws it.
    struct Forge: CustomTestStringConvertible, Sendable {
        let look: SharedLook.ID
        var theme: SharedTheme { (SharedLook.named(look) ?? .standard).theme("forge") }
        var swatch: Swatch { theme.dark }
        var glass: SharedTheme.Glass { theme.glass! }
        var ambient: SharedTheme.Ambient { theme.ambient! }
        var testDescription: String { "Forge in \(look)" }

        /// Every ground a card or a screen's text can sit on: the flat background, both ends of the gradient and
        /// the glow's center over the gradient's top (the brightest point).
        var grounds: [(String, RGB)] {
            [("background", swatch.background), ("top", ambient.top), ("bottom", ambient.bottom),
             ("glow", ambient.peak(accent: swatch.accent))]
        }
    }

    static let forges = [Forge(look: .standard)]
    let theme = SharedTheme.forge
    var swatch: Swatch { theme.dark }
    var ambient: SharedTheme.Ambient { theme.ambient! }

    /// Every theme whose cards are glass describes the glass; Forge's are glass in every appearance.
    @Test func aGlassStyleHasItsGlass() {
        for theme in SharedTheme.all {
            for scheme in [ColorScheme.dark, .light] where theme.cardStyle(for: scheme) == .glass {
                #expect(theme.glass(for: scheme) != nil, "\(theme.name)")
            }
        }
        #expect(theme.glass(for: .dark) == theme.glass)
    }

    /// The swatch's opaque surfaces are what the glass fills come to over the background, so code that needs one
    /// value (a sheet, a widget, the contrast tests) draws what the glass looks like.
    @Test(arguments: forges) func theOpaqueSurfacesMatchTheGlass(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        #expect(close(glass.card(over: swatch.background), swatch.card))
        #expect(close(glass.tint.blended(over: swatch.background, opacity: glass.tileFill), swatch.field))
    }

    /// Every pair `SharedTheme.contrastPairs` holds on the card, held on a glass card over every ground.
    @Test(arguments: forges) func aGlassCardReadsOverEveryGround(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        let onCard = SharedTheme.contrastPairs.filter { $0.bg == .card }
        for (name, ground) in grounds {
            let card = glass.card(over: ground)
            for pair in onCard {
                let ratio = swatch[pair.fg].contrast(with: card)
                #expect(ratio >= pair.minimum, "\(pair) over \(name): \(ratio)")
            }
        }
    }

    /// A stat tile's figure and caption read on the tile inside a glass card, over every ground.
    @Test(arguments: forges) func aGlassTileReadsOverEveryGround(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        for (name, ground) in grounds {
            let tile = glass.tile(over: ground)
            #expect(swatch.text.contrast(with: tile) >= 7, "text on a tile over \(name)")
            #expect(swatch.dim.contrast(with: tile) >= 4.5, "dim on a tile over \(name)")
        }
    }

    /// What a field carries (an input's text, a secondary button's accent label, a placeholder) reads on the
    /// see-through field inside a glass card, over every ground.
    @Test(arguments: forges) func aGlassFieldReadsOverEveryGround(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        let onField = SharedTheme.contrastPairs.filter { $0.bg == .field }
        #expect(!onField.isEmpty)
        for (name, ground) in grounds {
            let field = glass.tile(over: ground)
            for pair in onField {
                let ratio = theme.fieldInk(pair.fg, for: .dark).contrast(with: field)
                #expect(ratio >= pair.minimum, "\(pair) over \(name): \(ratio)")
            }
            #expect(swatch.text.contrast(with: field) >= 7, "text in a field over \(name)")
        }
    }

    /// Field ink moves only as far as it must: unchanged without glass, and the accent stays an orange.
    @Test func fieldInkMovesOnlyWhereGlassNeedsIt() {
        for role in ColorRole.allCases {
            #expect(SharedTheme.midnightSun.fieldInk(role, for: .dark) == SharedTheme.midnightSun.dark[role])
        }
        #expect(theme.fieldInk(.text, for: .dark) == swatch.text)
        #expect(theme.fieldInk(.dim, for: .dark) == swatch.dim)
        let ink = theme.fieldInk(.accent, for: .dark)
        #expect(ink != swatch.accent && ink.red > ink.green && ink.green > ink.blue)
    }

    /// What sits on the screen's own ground (section labels, the title, warnings) reads on all of it.
    @Test(arguments: forges) func theAmbientGroundReads(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        let onGround = SharedTheme.contrastPairs.filter { $0.bg == .background }
        for (name, ground) in grounds {
            for pair in onGround {
                let ratio = swatch[pair.fg].contrast(with: ground)
                #expect(ratio >= pair.minimum, "\(pair) over \(name): \(ratio)")
            }
        }
    }

    /// The surfaces still step up from the ground: card, field, raised, line.
    @Test(arguments: forges) func theSurfacesStillStepUp(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        let order: [ColorRole] = [.background, .card, .field, .raised, .line]
        let lum = order.map { swatch[$0].luminance }
        #expect(lum == lum.sorted())
        #expect(glass.tileFill > glass.fill && glass.border > glass.tileFill)
    }

    /// The glow's end radius is the asked fraction of the distance to the farthest corner.
    @Test func theGlowReachesItsFractionOfTheScreen() {
        let size = CGSize(width: 400, height: 800)
        // From (328, 64), the farthest corner is the bottom leading one.
        let far = hypot(328.0, 736.0)
        #expect(abs(ambient.endRadius(in: size) - far * 0.46) < 0.01)
    }

    /// Cards round to the glass corners: 22 for a card, 16 for a compact card and a stat tile.
    @Test(arguments: forges) func glassCornersAreFromTheScale(_ forge: Forge) {
        let (theme, swatch, glass, grounds) = (forge.theme, forge.swatch, forge.glass, forge.grounds)
        #expect(glass.radius(for: .regular) == Radius.widget && glass.radius(for: .rows) == Radius.widget)
        #expect(glass.radius(for: .compact) == Radius.widgetInset)
    }

    func close(_ a: RGB, _ b: RGB) -> Bool {
        [(a.red, b.red), (a.green, b.green), (a.blue, b.blue)].allSatisfy { abs($0 - $1) * 255 <= 1.01 }
    }
}
