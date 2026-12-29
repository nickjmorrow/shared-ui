import SwiftUI
#if os(iOS)
    import UIKit
    import WidgetKit
#endif

/// Season app icons: one look chosen for icons and widgets, shared by every app, and each iPhone or iPad app
/// switching to its own icon for it.
///
/// An app carries one alternate icon set per look, `AppIcon-<look id>` (with
/// `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS`), joins the `sharedGroup` app group and puts
/// `.followsLookIcons()` on its root view; `SeasonIconsRow` in its settings makes the choice. iOS lets an app change
/// its icon only while it is active, and says so with its own alert, so each app switches when next opened.
///
/// The Mac is not covered: nothing here changes a Mac icon (the look file switches those outside the app).
///
/// Nothing here sets `SharedLook.current`: screens are not recoloured.
public enum LookIcons {
    /// The app group every app that follows the season icons shares.
    public static let sharedGroup = "group.com.nicholai.looks"

    /// The look chosen for icons (and widgets), shared by every app; nil until one is chosen.
    public static var chosen: SharedLook.ID? {
        get { chosen(in: UserDefaults(suiteName: sharedGroup)) }
        set { choose(newValue, in: UserDefaults(suiteName: sharedGroup)) }
    }

    static func chosen(in store: UserDefaults?) -> SharedLook.ID? {
        store?.string(forKey: SharedLook.defaultsKey).map { SharedLook.ID(rawValue: $0) }
    }

    static func choose(_ look: SharedLook.ID?, in store: UserDefaults?) {
        if let look {
            store?.set(look.rawValue, forKey: SharedLook.defaultsKey)
        } else {
            store?.removeObject(forKey: SharedLook.defaultsKey)
        }
    }

    /// The alternate icon set's name for a look: `AppIcon-<id>`.
    public static func iconName(for look: SharedLook.ID) -> String { "AppIcon-\(look.rawValue)" }

    /// The alternate icon sets an Info.plist declares, for iPhone and iPad.
    static func declaredAlternates(in info: [String: Any]) -> Set<String> {
        var names: Set<String> = []
        for key in ["CFBundleIcons", "CFBundleIcons~ipad"] {
            let icons = info[key] as? [String: Any]
            let alternates = icons?["CFBundleAlternateIcons"] as? [String: Any]
            names.formUnion(alternates.map { Array($0.keys) } ?? [])
        }
        return names
    }

    /// The looks an app with this Info.plist has an icon for.
    static func carriedLooks(in info: [String: Any]) -> [SharedLook] {
        let declared = declaredAlternates(in: info)
        return SharedLook.all.filter { declared.contains(iconName(for: $0.id)) }
    }

    /// The icon to set, or nil to leave it alone: nothing chosen, the app doesn't carry that set, or it is already on.
    static func wantedChange(chosen: SharedLook.ID?, declared: Set<String>, current: String?) -> String? {
        guard let chosen else { return nil }
        let name = iconName(for: chosen)
        return declared.contains(name) && name != current ? name : nil
    }

    /// Brings this app up to the chosen look, on iPhone and iPad: copies the choice into `appGroup` when given, so
    /// the app's widgets follow it, reloads their timelines, and switches the icon if the app carries one for it.
    /// Does nothing when nothing is chosen.
    ///
    /// On the Mac and everywhere else it does nothing at all. It is the app's to call: extensions have no icon to set.
    @available(iOSApplicationExtension, unavailable)
    @MainActor public static func apply(appGroup: String? = nil) async {
        #if os(iOS)
            guard let look = chosen else { return }
            if let appGroup {
                SharedLook.save(look, appGroup: appGroup)
                WidgetCenter.shared.reloadAllTimelines()
            }
            await switchIcon()
        #endif
    }

    #if os(iOS)
        @MainActor private static var changingIcon = false

        @available(iOSApplicationExtension, unavailable)
        @MainActor private static func switchIcon() async {
            let app = UIApplication.shared
            let declared = declaredAlternates(in: Bundle.main.infoDictionary ?? [:])
            func wanted() -> String? { wantedChange(chosen: chosen, declared: declared, current: app.alternateIconName) }
            guard !changingIcon, app.supportsAlternateIcons, wanted() != nil else { return }
            changingIcon = true
            defer { changingIcon = false }
            // iOS cancels an icon change asked for while the scene is still coming up, so let it settle first.
            try? await Task.sleep(for: .seconds(1))
            // Asked again after each switch: a choice made meanwhile is the one that counts. Twice at most, so an iOS
            // that reports success without changing the name can't keep it asking.
            for _ in 0..<2 {
                guard let name = wanted() else { return }
                do {
                    try await app.setAlternateIconName(name)
                } catch {
                    AppLog.store.failed("setting the season icon", id: name, error)
                    return
                }
            }
        }
    #endif
}

@available(iOSApplicationExtension, unavailable)
public extension View {
    /// Runs `LookIcons.apply` each time the scene becomes active (at launch and on coming back). Put it once on the
    /// app's root view. It does nothing on the Mac.
    func followsLookIcons(appGroup: String? = nil) -> some View {
        modifier(FollowsLookIcons(appGroup: appGroup))
    }
}

@available(iOSApplicationExtension, unavailable)
private struct FollowsLookIcons: ViewModifier {
    let appGroup: String?
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await LookIcons.apply(appGroup: appGroup) } }
        }
    }
}

#if !os(watchOS)
    /// The "Season icons" settings row: a menu of the looks this app carries an icon for. It applies at once here;
    /// other apps follow when next opened. It draws nothing where there is no icon to offer (the Mac, or an app
    /// without the icon sets). Put it in a `RowGroup`, or a `Form` with `.rowsInList()`.
    @available(iOSApplicationExtension, unavailable)
    public struct SeasonIconsRow: View {
        let appGroup: String?
        let looks: [SharedLook]
        @State private var chosen: SharedLook.ID?
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.rowsInList) private var inList

        public init(appGroup: String? = nil) {
            #if os(iOS)
                self.init(appGroup: appGroup, looks: LookIcons.carriedLooks(in: Bundle.main.infoDictionary ?? [:]))
            #else
                self.init(appGroup: appGroup, looks: [])
            #endif
        }

        init(appGroup: String?, looks: [SharedLook]) {
            self.appGroup = appGroup
            self.looks = looks
            _chosen = State(initialValue: LookIcons.chosen)
        }

        public var body: some View {
            if !looks.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    PickerRow("Season icons", selection: selection, options: looks.map { Optional($0.id) }) { id in
                        id.flatMap { SharedLook.named($0)?.name } ?? "Not set"
                    }
                    Text("Each app switches the next time you open it.")
                        .textRole(.footnote)
                        .foregroundStyle(ThemeColor.dim)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, inList ? 0 : Space.l)
                        .padding(.bottom, inList ? 0 : Space.m)
                }
                // Another app may have changed it since.
                .onChange(of: scenePhase, initial: true) { chosen = LookIcons.chosen }
            }
        }

        private var selection: Binding<SharedLook.ID?> {
            Binding(get: { chosen }, set: { look in
                chosen = look
                LookIcons.chosen = look
                Task { await LookIcons.apply(appGroup: appGroup) }
            })
        }
    }
#endif
