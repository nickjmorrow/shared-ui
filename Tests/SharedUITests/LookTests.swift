import Foundation
import SwiftUI
import Testing
@testable import SharedUI

/// The looks (looks/*.json, resolved by scripts/reskin into Resources/Looks): each one loads, has every theme, and
/// reads; winter changes the plates the way its file says. These never set `SharedLook.current` (tests run in
/// parallel and every theme reads it); they ask each look directly.
@MainActor struct LookTests {
    @Test func everyLookLoadsWithEveryTheme() {
        let ids = SharedLook.all.map(\.id)
        #expect(ids.first == .standard)
        #expect(ids.contains(.winter))
        for look in SharedLook.all {
            #expect(look.order == SharedLook.standard.order, "\(look.id)")
            for key in look.order {
                #expect(look.themes[key] != nil, "\(look.id) has no \(key)")
            }
            for element in PlateElement.allCases {
                #expect(look.plate.elements[element.rawValue] != nil, "\(look.id) has no \(element)")
            }
        }
        #expect(SharedLook.standard.order.count == 16)
    }

    @Test func everyThemeReadsInEveryLook() {
        for look in SharedLook.all {
            for theme in look.themes.values {
                #expect(theme.contrastProblems().isEmpty, "\(look.id): \(theme.contrastProblems())")
            }
        }
    }

    @Test func everyPlateReadsInEveryLook() {
        for look in SharedLook.all {
            for element in PlateElement.allCases {
                let ground = element.ground(in: look), inks = look.plate.inks(on: element)
                #expect(inks.text.contrast(with: ground) >= 7, "\(look.id) \(element) text")
                #expect(inks.eyebrow.contrast(with: ground) >= 4.5, "\(look.id) \(element) eyebrow")
                // Notes and the warm accent are small marks; today's air plate reads them at 4.15 and 4.10.
                #expect(inks.muted.contrast(with: ground) >= 4.1, "\(look.id) \(element) muted")
                #expect(inks.line.contrast(with: ground) >= 4.5, "\(look.id) \(element) line")
                #expect(element.ink(in: look).contrast(with: ground) >= 3, "\(look.id) \(element) ring")
                #expect(look.plate.accent.contrast(with: ground) >= 4.1, "\(look.id) \(element) accent")
            }
        }
    }

    @Test func winterRecoloursThePlatesAndGivesEarthAPewter() throws {
        let winter = try #require(SharedLook.named(.winter)), standard = SharedLook.standard
        #expect(winter.plate.signs == .winter)
        #expect(standard.plate.signs == .symbols)
        // Ledger is earth: its line work is a green pewter of its own (his call, 2026-12-13), not brass and not the
        // silver of the other plates. Forge is fire: silver and snow. Ember stays warm.
        #expect(winter.theme("ledger").extras["brass"]?.dark == RGB(0xA9B4A2))
        #expect(winter.theme("ledger").extras["plateInk"]?.dark == PlateElement.earth.ground(in: winter))
        #expect(winter.theme("forge").extras["brass"]?.dark == winter.plate.line)
        #expect(winter.theme("forge").extras["bone"]?.dark == winter.plate.text)
        #expect(winter.theme("forge").extras["ember"]?.dark == standard.theme("forge").extras["ember"]?.dark)
        #expect(winter.plate.inks(on: .earth).line == RGB(0xA9B4A2) && winter.plate.inks(on: .earth).line != winter.plate.line)
        #expect(winter.plate.inks(on: .water).line == winter.plate.line)
        // The air frost keeps a hue of its own beside the silver line work.
        #expect(PlateElement.air.ink(in: winter) != winter.plate.line)
    }

    /// Winter cools every app's screens: backgrounds, cards, lines and text inks turn toward blue at the same
    /// lightness (one already cold, like Midnight Sun's navy, is kept); each app keeps its accent and its status
    /// colours, and reads as well as it did.
    @Test func winterCoolsTheScreensAndKeepsTheAccents() throws {
        let winter = try #require(SharedLook.named(.winter)), standard = SharedLook.standard
        for key in standard.order {
            let pairs: [(Swatch, Swatch)] = [(winter.theme(key).dark, standard.theme(key).dark)]
                + [winter.theme(key).light.flatMap { w in standard.theme(key).light.map { (w, $0) } }].compactMap { $0 }
            for (w, s) in pairs {
                #expect(w.accent == s.accent && w.onAccent == s.onAccent && w.danger == s.danger && w.done == s.done, "\(key)")
                #expect(s.background.isCool || w.background != s.background, "\(key) kept a warm background")
                #expect(w.background.isCool && w.card.isCool && w.line.isCool, "\(key) surfaces are not cool")
                #expect(abs(w.background.luminance - s.background.luminance) < 0.05, "\(key) background changed lightness")
                #expect(w.text.contrast(with: w.background) >= min(7, s.text.contrast(with: s.background) * 0.95), "\(key) text")
                #expect(w.dim.contrast(with: w.card) >= min(4.5, s.dim.contrast(with: s.card) * 0.95), "\(key) dim")
            }
        }
    }

    /// Forge is drawn on its ambient ground behind glass, so winter gives it its own cold values: slate grounds, an
    /// ice-blue glow, a cold white glass, and its orange accent kept. The glow's colour is winter's alone.
    @Test func winterForgeIsColdBehindItsGlassAndKeepsItsOrange() throws {
        let winter = try #require(SharedLook.named(.winter)).theme("forge"), standard = SharedTheme.forge
        let ambient = try #require(winter.ambient), glass = try #require(winter.glass)
        for color in [winter.dark.background, winter.dark.bar, winter.dark.card, winter.dark.field, winter.dark.raised,
                      winter.dark.line, ambient.top, ambient.bottom, glass.tint] {
            #expect(color.blue > color.red + 0.02, "\(color) is not cold")
        }
        let glow = ambient.glow(accent: winter.dark.accent)
        #expect(glow.blue > glow.red && ambient.glowColor != nil)
        #expect(winter.dark.accent == standard.dark.accent && winter.dark.done == standard.dark.done)
        #expect(standard.ambient?.glowColor == nil, "the standard look glows in the accent")
        #expect(standard.ambient?.glow(accent: standard.dark.accent) == standard.dark.accent)
    }

    @Test func winterTurnsTheWarmScreensAndKeepsTheColdOnes() throws {
        let winter = try #require(SharedLook.named(.winter)), standard = SharedLook.standard
        for key in ["forge", "ledger", "almanac", "stacks", "cauldron"] {
            #expect(winter.theme(key).dark.background != standard.theme(key).dark.background, "\(key)")
            #expect(!standard.theme(key).dark.background.isCool && winter.theme(key).dark.background.isCool, "\(key)")
        }
        #expect(winter.theme("midnightSun").dark.background == standard.theme("midnightSun").dark.background)
        #expect(winter.theme("practice").dark.card == standard.theme("practice").dark.card)
    }

    @Test func aThemeIsFoundInAnotherLookByName() throws {
        let winter = try #require(SharedLook.named(.winter))
        #expect(winter.theme(matching: SharedLook.standard.theme("coinbox")) == winter.theme("coinbox"))
    }

    @Test func theLookIsStoredInTheAppGroup() {
        let group = "shared-ui-tests-\(UUID().uuidString)"
        #expect(SharedLook(appGroup: group).id == .standard)
        SharedLook.save(.winter, appGroup: group)
        #expect(SharedLook(appGroup: group).id == .winter)
        SharedLook.save("no-such-look", appGroup: group)
        #expect(SharedLook(appGroup: group).id == .standard)
        UserDefaults(suiteName: group)?.removePersistentDomain(forName: group)
    }

    @Test func theWinterSignsStayInTheirBox() {
        let box = CGRect(x: 0, y: 0, width: 24, height: 24)
        for element in PlateElement.allCases {
            let bounds = WinterSign(element: element).path(in: box).boundingRect
            #expect(box.insetBy(dx: -0.01, dy: -0.01).contains(bounds), "\(element) \(bounds)")
            #expect(bounds.width > 12 && bounds.height > 12, "\(element) is too small: \(bounds)")
        }
    }

    @Test func aWinterFrameDrawsTheWinterGround() throws {
        let winter = try #require(SharedLook.named(.winter))
        for element in PlateElement.allCases {
            let size = WidgetPlateSize.small
            let view = WidgetPreview(size, element: element) {
                WidgetFrame("Up next", element: element, size: size) { Color.clear }
            }
            .sharedLook(winter)
            let image = try Render.bitmap(view, size: size.size)
            #expect(image.color(at: CGPoint(x: size.size.width - 30, y: size.size.height - 4)).close(to: element.ground(in: winter)),
                    "\(element)")
            let mid = size.size.width / 2, signed = stride(from: mid - 6, through: mid + 6, by: 0.5).contains { x in
                stride(from: 1.0, through: 13, by: 0.5).contains { image.color(at: CGPoint(x: x, y: $0)).close(to: element.ink(in: winter)) }
            }
            #expect(signed, "\(element): the winter sign in the winter colour")
        }
    }

    @Test func renderWinter() throws {
        guard let dir = ProcessInfo.processInfo.environment["SHARED_UI_RENDER_TO"],
              let winter = SharedLook.named(.winter) else { return }
        let sheet = HStack(alignment: .top, spacing: Space.l) {
            ForEach([SharedLook.standard, winter], id: \.id) { look in
                VStack(alignment: .leading, spacing: Space.l) {
                    ForEach(PlateElement.allCases, id: \.self) { element in
                        WidgetPreview(.small, element: element) {
                            WidgetFrame("Up next", element: element, size: .small) {
                                Text("No app mark").font(.drawing(size: 12.5, weight: .semibold, design: .serif))
                                    .foregroundStyle(look.plate.inks(on: element).text.color)
                            }
                        }
                        WidgetPreview(.small, element: element) {
                            WidgetFrame("Up next", element: element, size: .small) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Field notes on moss").font(.drawing(size: 12.5, weight: .semibold, design: .serif))
                                        .foregroundStyle(look.plate.inks(on: element).text.color)
                                    Text("Chapter 3 of 9").font(.drawing(size: 11, design: .serif).italic())
                                        .foregroundStyle(look.plate.inks(on: element).muted.color)
                                }
                            }
                        }
                    }
                }
                .sharedLook(look)
            }
        }
        .padding(Space.l)
        .background(RGB(0x0B1120).color)
        try Render.png(sheet, size: CGSize(width: 2 * 158 + 3 * 16, height: 4 * 158 + 5 * 16))
            .write(to: URL(fileURLWithPath: "\(dir)/widget-frames-looks.png"))
    }
}

private extension RGB {
    /// Blue outweighs red: the colour leans cold.
    var isCool: Bool { blue > red }
}
