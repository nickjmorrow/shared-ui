import Foundation
import SwiftUI
import Synchronization

/// A look: every app theme and the plates (widget grounds, element colours, line and text inks, signs), as one value.
/// Each look is a file in `looks/` (what a person edits), resolved by `scripts/reskin` into the package's
/// `Resources/Looks/<id>.json`, which this reads. `standard` is today's look; another look is a reskin of everything.
///
/// The look is chosen per app at launch, before the theme, and a widget follows its app through the app group:
///
/// ```swift
/// init() {
///     SharedLook.current = SharedLook(appGroup: "group.com.example.ledger")
///     SharedTheme.appDefault = .ledger
/// }
/// ```
///
/// The app switches with `SharedLook.save(.winter, appGroup:)`, sets `SharedLook.current` and reloads its widget
/// timelines; its own screens follow on the next launch (or at once where the root view reads `sharedLook`).
public struct SharedLook: Sendable, Hashable, Codable {
    /// A look's file name in `Resources/Looks`: `standard`, `winter`, any other look file.
    public struct ID: RawRepresentable, Sendable, Hashable, Codable, ExpressibleByStringLiteral, CustomStringConvertible {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(stringLiteral value: String) { rawValue = value }
        public var description: String { rawValue }

        public static let standard: ID = "standard"
        public static let winter: ID = "winter"
    }

    /// The plates' values in this look.
    public struct Plate: Sendable, Hashable, Codable {
        /// One element's plate: its ground (the icon's tile, the widget's ground) and its own colour (ring, sign).
        /// Line, text, muted and eyebrow are set where this element differs from the look's (winter's earth keeps brass).
        public struct Element: Sendable, Hashable, Codable {
            public var ground: RGB
            public var ink: RGB
            public var line: RGB?
            public var text: RGB?
            public var muted: RGB?
            public var eyebrow: RGB?
        }

        /// How the element signs are drawn: SF Symbols (triangle, diamond, sparkle, moon) or the winter forms.
        public enum Signs: String, Sendable, Hashable, Codable { case symbols, winter }

        public var elements: [String: Element]
        public var line: RGB
        public var text: RGB
        public var muted: RGB
        public var eyebrow: RGB
        /// The warm accent (the plates' vermilion), the one spark that stays in every look so far.
        public var accent: RGB
        public var signs: Signs

        public func element(_ element: PlateElement) -> Element {
            elements[element.rawValue] ?? Element(ground: RGB(0x000000), ink: line)
        }

        /// The plate's four inks on one element.
        public struct Inks: Sendable, Hashable {
            public var line, text, muted, eyebrow: RGB
        }

        /// Line, text, muted and eyebrow on an element's plate (the look's own where the element sets none).
        public func inks(on element: PlateElement?) -> Inks {
            let own = element.map(self.element)
            return Inks(line: own?.line ?? line, text: own?.text ?? text, muted: own?.muted ?? muted,
                        eyebrow: own?.eyebrow ?? eyebrow)
        }
    }

    public var id: ID
    public var name: String
    /// The theme keys in their order (`SharedTheme.all`).
    public var order: [String]
    public var themes: [String: SharedTheme]
    public var plate: Plate

    /// The look with this id, from the package's resources; nil if there is no such file.
    public static func named(_ id: ID) -> SharedLook? { LookCache.shared.look(id) }

    /// Every look the package carries.
    public static var all: [SharedLook] { LookCache.shared.all }

    /// Today's look. Always present (a test checks it).
    public static var standard: SharedLook { named(.standard) ?? LookCache.empty }

    /// Stores a look where the app's widgets read it.
    public static func save(_ id: ID, appGroup: String) {
        UserDefaults(suiteName: appGroup)?.set(id.rawValue, forKey: defaultsKey)
    }

    /// The key the look is stored under in the app group's defaults.
    public static let defaultsKey = "sharedLook"

    /// The look drawn where no `.sharedLook(_:)` reaches: standard until the app sets it.
    public static var current: SharedLook {
        get { currentStore.withLock { $0 } }
        set { currentStore.withLock { $0 = newValue } }
    }

    /// The theme with this key (`forge`, `ledger`…) in this look, else in the standard look.
    public func theme(_ key: String) -> SharedTheme {
        themes[key] ?? SharedLook.standard.themes[key] ?? LookCache.fallbackTheme
    }

    /// The theme in this look with the same name as `theme` (how a theme chosen in one look is found in another).
    public func theme(matching theme: SharedTheme) -> SharedTheme {
        themes.values.first { $0.name == theme.name } ?? theme
    }
}

public extension SharedLook {
    /// The look stored in an app group's defaults; the standard look when none is stored or it can't be found.
    init(appGroup: String) {
        let stored = UserDefaults(suiteName: appGroup)?.string(forKey: Self.defaultsKey)
        self = stored.flatMap { Self.named(ID(rawValue: $0)) } ?? .standard
    }
}

private let currentStore = Mutex<SharedLook>(.standard)

/// Decodes each look file once per process.
private final class LookCache: @unchecked Sendable {
    static let shared = LookCache()
    static let fallbackTheme: SharedTheme = {
        let ground = RGB(0x111111), text = RGB(0xEEEEEE), mid = RGB(0x999999)
        return SharedTheme(name: "Fallback", dark: Swatch(
            background: ground, bar: ground, card: ground, field: ground, raised: ground, line: mid,
            text: text, dim: mid, faint: mid, accent: text, accentBright: text, onAccent: ground,
            done: text, danger: text, warning: text, info: text, record: text))
    }()
    static let empty = SharedLook(id: .standard, name: "Missing", order: [], themes: [:],
                                  plate: .init(elements: [:], line: RGB(0xC9A85C), text: RGB(0xE8DCC0),
                                               muted: RGB(0x8D8A80), eyebrow: RGB(0xC9A85C), accent: RGB(0xCF6F45),
                                               signs: .symbols))

    private let lock = NSLock()
    private var looks: [SharedLook.ID: SharedLook] = [:]

    static var folder: URL? { Bundle.module.resourceURL?.appendingPathComponent("Looks") }

    func look(_ id: SharedLook.ID) -> SharedLook? {
        lock.lock()
        defer { lock.unlock() }
        if let look = looks[id] { return look }
        guard let url = Self.folder?.appendingPathComponent("\(id.rawValue).json"),
              let data = try? Data(contentsOf: url),
              let look = try? JSONDecoder().decode(SharedLook.self, from: data) else { return nil }
        looks[id] = look
        return look
    }

    var all: [SharedLook] {
        let files = Self.folder.flatMap { try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil) } ?? []
        let ids = files.filter { $0.pathExtension == "json" }.map { SharedLook.ID(rawValue: $0.deletingPathExtension().lastPathComponent) }
        let looks = ids.compactMap(look)
        return looks.sorted { ($0.id == .standard ? "" : $0.id.rawValue) < ($1.id == .standard ? "" : $1.id.rawValue) }
    }
}

private struct SharedLookKey: EnvironmentKey {
    static var defaultValue: SharedLook { SharedLook.current }
}

public extension EnvironmentValues {
    /// The look the views below draw in: the nearest `.sharedLook(_:)`, else `SharedLook.current`.
    var sharedLook: SharedLook {
        get { self[SharedLookKey.self] }
        set { self[SharedLookKey.self] = newValue }
    }
}

public extension View {
    /// Draws the views below in another look: its plates, and the same theme as above taken from that look (a preview,
    /// or a settings screen showing the looks side by side).
    func sharedLook(_ look: SharedLook) -> some View {
        transformEnvironment(\.sharedTheme) { $0 = look.theme(matching: $0) }
            .environment(\.sharedLook, look)
    }
}

extension SharedLook {
    /// The values the code draws with now, as a look (the dump test's source).
    static func dumpSource() -> SharedLook {
        let keys = ["midnightSun", "forge", "coinbox", "ledger", "grimoire", "practice", "almanac", "omen", "sprig", "tend",
                    "haunt", "cauldron", "stacks", "hecate", "daily", "lore", "lantern"]
        var elements: [String: Plate.Element] = [:]
        for element in PlateElement.allCases {
            let v = SharedTheme.plateValues(element)
            elements[element.rawValue] = Plate.Element(ground: v.ground, ink: v.ink)
        }
        let ink = SharedLook.current.plate
        return SharedLook(id: .standard, name: "Standard", order: keys,
                          themes: Dictionary(uniqueKeysWithValues: zip(keys, SharedTheme.all)),
                          plate: Plate(elements: elements, line: ink.line, text: ink.text, muted: ink.muted,
                                       eyebrow: ink.eyebrow, accent: ink.accent, signs: ink.signs))
    }
}
