import SwiftUI
import Testing
@testable import SharedUI

/// Hecate's own palette (0.13.0): dark only, its own greys instead of the platform's, the extras its screens draw,
/// an 11 pt text floor, and soft tints on extras. The old `a…` extras stay one more release, so a bump draws no
/// magenta.
@MainActor struct HecateThemeTests {
    let hecate = SharedLook.standard.theme("hecate")

    @Test func hecateIsDarkOnlyWithItsOwnGreys() {
        #expect(hecate.isDarkOnly)
        #expect(!hecate.usesSystemColors)
        let d = hecate.dark
        #expect(d.background == RGB(0x0B0E0D) && d.bar == RGB(0x1B1D1E) && d.card == RGB(0x111312))
        // raised is #222524, not the asked #252827: lines sit above raised (#242625 is the outline Hecate draws most).
        #expect(d.field == RGB(0x1C1E1D) && d.raised == RGB(0x222524) && d.line == RGB(0x242625))
        #expect(d.text == RGB(0xEEEEEE) && d.dim == RGB(0x929292) && d.faint == RGB(0x777777))
        #expect(d.accent == RGB(0xA893F0) && d.onAccent == RGB(0x140B2E) && d.info == RGB(0x0A84FF))
        #expect(hecate.contrastProblems().isEmpty, "\(hecate.contrastProblems())")
    }

    @Test func hecateHasItsNewExtrasAndKeepsTheOldOnesForNow() {
        let new: [String: (UInt32, Bool, Double)] = [
            "working": (0x0098D6, false, 1), "waiting": (0xD4A72C, false, 1), "rowText": (0xC4C4C4, false, 1),
            "hover": (0xFFFFFF, true, 0.04), "well": (0x171918, true, 1), "rule": (0x191B1A, true, 1),
            "lineStrong": (0x383B3A, true, 1), "projectBlue": (0x4C6FA5, true, 1), "projectGreen": (0x4F8A74, true, 1),
            "projectRust": (0xA5694F, true, 1), "projectPlum": (0x8A5FA0, true, 1), "projectOchre": (0x9A7A2E, true, 1),
            "projectTeal": (0x3F8A93, true, 1), "projectRose": (0xA0566B, true, 1), "projectGrey": (0x6B7280, true, 1),
        ]
        for (name, (hex, surface, opacity)) in new {
            let extra = hecate.extras[name]
            #expect(extra?.dark == RGB(hex) && extra?.isSurface == surface && extra?.opacity == opacity, "\(name)")
            #expect(extra?.light == nil, "\(name) has a light value in a dark-only theme")
        }
        let old = hecate.extras.keys.filter { $0.hasPrefix("a") && $0.dropFirst().first?.isUppercase == true }
        #expect(old.count == 31, "the a… extras go in the release after Hecate has moved")
        #expect(hecate.extras.values.allSatisfy { $0.light == nil })
    }

    @Test func onlyHecateHasATextFloor() {
        #expect(hecate.textFloor == 11)
        for key in SharedLook.standard.order where key != "hecate" {
            #expect(SharedLook.standard.theme(key).textFloor == nil, "\(key)")
        }
    }

    @Test func theFloorRaisesOnlyTheSmallRoles() {
        for role in TextRole.allCases {
            let base = role.baseSize
            #expect(RoleFont.base(role.style, fixed: role.isFixedBase ? base : nil, density: .standard, floor: nil) == base)
            #expect(RoleFont.base(role.style, fixed: role.isFixedBase ? base : nil, density: .standard, floor: 11) == max(base, 11))
        }
        #if os(macOS)
        #expect(TextRole.caption.baseSize == 10)
        #endif
    }

    @Test func anExtraTakesASoftTint() {
        let tint = ThemeExtra("working").soft(.edge)
        #expect(tint.extra == ThemeExtra("working") && tint.tint == .edge)
        #expect(SoftTint.edge.opacity == 0.35)
        #expect(ThemeExtra("waiting").soft().tint == .callout)
        var environment = EnvironmentValues()
        environment.sharedTheme = hecate
        environment.colorScheme = .dark
        #expect(tint.resolve(in: environment).resolve(in: environment) == RGB(0x0098D6).color.opacity(0.35).resolve(in: environment))
    }
}
