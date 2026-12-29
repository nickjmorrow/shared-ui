import Foundation
import SwiftUI
import Testing
@testable import SharedUI

/// Season icons: the icon names, what gets set when, and where the choice is kept. These never write the real shared
/// group (`LookIcons.chosen`'s setter): the store is injected.
@MainActor
struct LookIconsTests {
    private func icons(_ names: String...) -> [String: Any] {
        ["CFBundleAlternateIcons": Dictionary(uniqueKeysWithValues: names.map { ($0, [String: Any]()) })]
    }

    @Test func anIconSetIsNamedForItsLook() {
        #expect(LookIcons.iconName(for: .winter) == "AppIcon-winter")
        #expect(LookIcons.iconName(for: .standard) == "AppIcon-standard")
    }

    @Test func declaredAlternatesReadsBothIconKeys() {
        let info: [String: Any] = [
            "CFBundleIcons": icons("AppIcon-standard"),
            "CFBundleIcons~ipad": icons("AppIcon-winter"),
        ]
        #expect(LookIcons.declaredAlternates(in: info) == ["AppIcon-standard", "AppIcon-winter"])
        #expect(LookIcons.declaredAlternates(in: ["CFBundleIcons": icons("AppIcon-winter")]) == ["AppIcon-winter"])
        #expect(LookIcons.declaredAlternates(in: [:]).isEmpty)
        #expect(LookIcons.declaredAlternates(in: ["CFBundleIcons": ["CFBundlePrimaryIcon": [String: Any]()]]).isEmpty)
    }

    @Test func onlyCarriedLooksAreOffered() {
        let info: [String: Any] = ["CFBundleIcons": icons("AppIcon-winter", "AppIcon-nosuchlook")]
        #expect(LookIcons.carriedLooks(in: info).map(\.id) == [.winter])
        #expect(LookIcons.carriedLooks(in: [:]).isEmpty)
    }

    @Test func theIconChangesOnlyWhenThereIsSomethingToChange() {
        let both: Set = ["AppIcon-standard", "AppIcon-winter"]
        #expect(LookIcons.wantedChange(chosen: nil, declared: both, current: nil) == nil)
        #expect(LookIcons.wantedChange(chosen: nil, declared: both, current: "AppIcon-winter") == nil)
        #expect(LookIcons.wantedChange(chosen: .winter, declared: [], current: nil) == nil)
        #expect(LookIcons.wantedChange(chosen: .winter, declared: ["AppIcon-standard"], current: nil) == nil)
        #expect(LookIcons.wantedChange(chosen: .winter, declared: both, current: "AppIcon-winter") == nil)
        #expect(LookIcons.wantedChange(chosen: .winter, declared: both, current: nil) == "AppIcon-winter")
        #expect(LookIcons.wantedChange(chosen: .standard, declared: both, current: "AppIcon-winter") == "AppIcon-standard")
        // Another kind of alternate icon (a time of day) is replaced too.
        #expect(LookIcons.wantedChange(chosen: .winter, declared: both, current: "AppIcon-dawn") == "AppIcon-winter")
    }

    @Test func theChoiceRoundTrips() throws {
        let suite = "LookIconsTests.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }

        #expect(LookIcons.chosen(in: store) == nil)
        LookIcons.choose(.winter, in: store)
        #expect(LookIcons.chosen(in: store) == .winter)
        // The same key `SharedLook.save` writes, so `SharedLook(appGroup:)` reads it.
        #expect(store.string(forKey: SharedLook.defaultsKey) == "winter")
        LookIcons.choose(nil, in: store)
        #expect(LookIcons.chosen(in: store) == nil)
        #expect(store.object(forKey: SharedLook.defaultsKey) == nil)
    }

    #if os(macOS)
        @Test func applyLeavesTheScreensLookAlone() async {
            let before = SharedLook.current
            await LookIcons.apply()
            await LookIcons.apply(appGroup: "LookIconsTests.unused")
            #expect(SharedLook.current == before)
        }
    #endif

    #if !os(watchOS)
        private func size(_ view: some View) -> CGSize {
            let root = view.sharedTheme(.forge)
            #if os(macOS)
                return NSHostingController(rootView: root).sizeThatFits(in: CGSize(width: 390, height: 10000))
            #else
                return UIHostingController(rootView: root).sizeThatFits(in: CGSize(width: 390, height: 10000))
            #endif
        }

        @Test func theRowDrawsWithItsCaption() {
            let row = SeasonIconsRow(appGroup: nil, looks: SharedLook.all)
            let plain = PickerRow("Season icons", selection: .constant("Winter"), options: ["Winter"])
            #expect(size(row).height > size(plain).height)
            #expect(size(RowGroup { row }).height > 0)
        }

        @Test func theRowDrawsNothingWithNoIconsToOffer() {
            let empty = size(RowGroup { SeasonIconsRow(appGroup: nil, looks: []) })
            let one = size(RowGroup { Text("A") })
            let withHidden = size(RowGroup {
                Text("A")
                SeasonIconsRow(appGroup: nil, looks: [])
            })
            #expect(withHidden.height == one.height)
            #expect(empty.height < one.height)
            // The test bundle declares no alternate icons, so the public row is hidden too.
            #expect(size(RowGroup { SeasonIconsRow() }).height == empty.height)
        }
    #endif

    @Test func aViewThatFollowsTheIconsRenders() {
        #if !os(watchOS)
            #expect(size(Text("Home").followsLookIcons()).height > 0)
        #endif
    }
}
