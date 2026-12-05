import SwiftUI

/// A color role resolved against the current theme and appearance. Use it anywhere SwiftUI takes a style:
/// `.foregroundStyle(ThemeColor.dim)`, `.background(ThemeColor.card, in: shape)`, `.fill(ThemeColor.accent)`.
/// Where SwiftUI wants a view (`listRowBackground`), use `ThemeColor.card.view`.
public struct ThemeColor: ShapeStyle, Sendable, Hashable {
    public let role: ColorRole

    public init(_ role: ColorRole) { self.role = role }

    public func resolve(in environment: EnvironmentValues) -> Color {
        environment.sharedTheme.swatch(for: environment.colorScheme)[role].color
    }

    /// The color as a view filling its space, for APIs that take a view.
    public var view: some View { Rectangle().fill(self) }

    public static let background = ThemeColor(.background)
    public static let bar = ThemeColor(.bar)
    public static let card = ThemeColor(.card)
    public static let field = ThemeColor(.field)
    public static let raised = ThemeColor(.raised)
    public static let line = ThemeColor(.line)
    public static let text = ThemeColor(.text)
    public static let dim = ThemeColor(.dim)
    public static let faint = ThemeColor(.faint)
    public static let accent = ThemeColor(.accent)
    public static let accentBright = ThemeColor(.accentBright)
    public static let onAccent = ThemeColor(.onAccent)
    public static let done = ThemeColor(.done)
    public static let danger = ThemeColor(.danger)
    public static let warning = ThemeColor(.warning)
    public static let info = ThemeColor(.info)
    public static let record = ThemeColor(.record)
}

/// One of the current theme's own colors (`SharedTheme.extras`), for what the shared roles don't cover: a kind tint,
/// a highlight, a chart stop. Name each one once in the app, then use it like a role:
/// `extension ThemeExtra { static let coral = ThemeExtra("coral") }`, `.foregroundStyle(ThemeExtra.coral)`.
/// A name the theme doesn't have draws magenta, so a typo is visible, not a crash.
public struct ThemeExtra: ShapeStyle, Sendable, Hashable {
    public let name: String

    public init(_ name: String) { self.name = name }

    public func resolve(in environment: EnvironmentValues) -> Color {
        (environment.sharedTheme.extra(name, for: environment.colorScheme) ?? RGB(0xFF00FF)).color
    }

    /// The color as a view filling its space, for APIs that take a view.
    public var view: some View { Rectangle().fill(self) }
}

private struct ThemeRoot: ViewModifier {
    let theme: SharedTheme
    func body(content: Content) -> some View {
        // The environment is set last (outermost) so the tint and the ground above resolve against this theme.
        content
            .tint(ThemeColor.accent)                // buttons and links take the tint; a root foregroundStyle would flatten them
            .background(ThemeColor.background, ignoresSafeAreaEdges: .all)
            .preferredColorScheme(theme.isDarkOnly ? .dark : nil)
            .environment(\.sharedTheme, theme)
    }
}

public extension View {
    /// The app's root look: sets the theme for everything below, the accent tint, the screen ground,
    /// and dark mode for a dark-only theme. Call it once, on the window's root view (and on each sheet's root on macOS).
    func sharedTheme(_ theme: SharedTheme) -> some View { modifier(ThemeRoot(theme: theme)) }

    /// For a `List` or `Form`: the theme's screen ground instead of the system gray. Rows still need
    /// `.listRowBackground(ThemeColor.card.view)`.
    func listSurface() -> some View {
        scrollContentBackground(.hidden).background(ThemeColor.background, ignoresSafeAreaEdges: .all)
    }

    /// For a scrolling screen that is not a `List`: the theme's screen ground behind it.
    func screenSurface() -> some View { background(ThemeColor.background, ignoresSafeAreaEdges: .all) }
}

public extension SharedTheme {
    /// A role as a plain `Color` that follows light and dark on its own. This is what an app's old `Theme` enum
    /// passes through while its screens still expect `Color` (see docs/adopting.md); new code uses `ThemeColor`,
    /// which also follows the theme in the environment.
    func color(_ role: ColorRole) -> Color { adaptive(dark: dark[role], light: light?[role]) }

    /// One of the theme's own colors as a plain `Color`; magenta if the theme has none by that name.
    func color(extra name: String) -> Color {
        guard let extra = extras[name] else { return RGB(0xFF00FF).color }
        return adaptive(dark: extra.dark, light: isDarkOnly ? nil : extra.light)
    }

    private func adaptive(dark: RGB, light: RGB?) -> Color {
        guard let light, light != dark else { return dark.color }
        #if canImport(UIKit)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .light ? light.platformColor : dark.platformColor })
        #else
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .aqua ? light.platformColor : dark.platformColor })
        #endif
    }
}
