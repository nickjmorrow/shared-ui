import SwiftUI

/// A color role resolved against the current theme and appearance. Use it anywhere SwiftUI takes a style:
/// `.foregroundStyle(ThemeColor.dim)`, `.background(ThemeColor.card, in: shape)`, `.fill(ThemeColor.accent)`.
/// Where SwiftUI wants a view (`listRowBackground`), use `ThemeColor.card.view`.
public struct ThemeColor: ShapeStyle, Sendable, Hashable {
    public let role: ColorRole

    public init(_ role: ColorRole) { self.role = role }

    public func resolve(in environment: EnvironmentValues) -> Color {
        let theme = environment.sharedTheme
        if theme.systemRoles.contains(role), let system = role.systemColor { return system }
        // In a glass theme the field is see-through like the card it sits in (opaque under Reduce Transparency).
        if role == .field, !environment.accessibilityReduceTransparency, let glass = theme.glass(for: environment.colorScheme) {
            return glass.tint.color.opacity(glass.tileFill)
        }
        return theme.swatch(for: environment.colorScheme)[role].color
    }

    /// The role as text on the field color: the role itself, except in a glass theme, where the see-through field
    /// over a glowing ground can pull it under 4.5:1 and it is nudged toward the text color (`SharedTheme.fieldInk`).
    /// For accent or status text inside an input or on a field-colored block; secondary buttons already use it.
    public var onField: FieldInk { FieldInk(role: role) }

    /// The color as a view filling its space, for APIs that take a view. `ThemeColor.card.view` as a list row's
    /// background is the glass fill in a theme whose cards are glass (opaque under Reduce Transparency).
    public var view: some View { RoleFill(role: role) }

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

    /// The role as a see-through fill behind content of the same role: `.background(ThemeColor.warning.soft(), in: shape)`
    /// for a callout, `ThemeColor.done.soft(.mark)` behind a marked run of text.
    public func soft(_ tint: SoftTint = .callout) -> ThemeTint { ThemeTint(role: role, tint: tint) }
}

/// How strong a role's see-through fill is, so no app writes its own opacity: three fills, and the outline around one.
public enum SoftTint: Double, Sendable, CaseIterable {
    /// A callout, banner or quote block: 12%.
    case callout = 0.12
    /// A tag: what `Chip` draws behind its text, 16%.
    case chip = 0.16
    /// A marked run in reading text, a search hit, a selected chip: 18%, the same as `ThemeOverlay.selection`.
    case mark = 0.18
    /// The tinted outline around a soft fill (a status pill's edge): 35%. An edge, not a fill: nothing reads on it.
    case edge = 0.35

    /// For code that needs the number (an attributed string's background): `color.opacity(SoftTint.mark.opacity)`.
    public var opacity: Double { rawValue }
}

/// A role at a `SoftTint` strength. Made with `ThemeColor.<role>.soft(_:)`.
public struct ThemeTint: ShapeStyle, Sendable, Hashable {
    public let role: ColorRole
    public let tint: SoftTint

    public func resolve(in environment: EnvironmentValues) -> Color {
        ThemeColor(role).resolve(in: environment).opacity(tint.opacity)
    }

    /// The tint as a view filling its space, for APIs that take a view.
    public var view: some View { Rectangle().fill(self) }
}

/// One of the current theme's own colors (`SharedTheme.extras`), for what the shared roles don't cover: a kind tint,
/// a highlight, a chart stop. Name each one once in the app, then use it like a role:
/// `extension ThemeExtra { static let coral = ThemeExtra("coral") }`, `.foregroundStyle(ThemeExtra.coral)`.
/// A name neither the theme nor `SharedTheme.appDefault` has draws magenta, so a typo is visible, not a crash.
public struct ThemeExtra: ShapeStyle, Sendable, Hashable {
    public let name: String

    public init(_ name: String) { self.name = name }

    public func resolve(in environment: EnvironmentValues) -> Color {
        // Where the app's theme doesn't reach (a widget's container background), the app's default has the extra.
        let theme = [environment.sharedTheme, SharedTheme.appDefault].first { $0.extras[name] != nil } ?? environment.sharedTheme
        let rgb = theme.extra(name, for: environment.colorScheme) ?? RGB(0xFF00FF)
        return rgb.color.opacity(theme.extras[name]?.opacity ?? 1)
    }

    /// The color as a view filling its space, for APIs that take a view.
    public var view: some View { Rectangle().fill(self) }

    /// The extra at a `SoftTint` strength, as `ThemeColor.<role>.soft(_:)` is for a role: Hecate's working and
    /// waiting pills and their edges.
    public func soft(_ tint: SoftTint = .callout) -> ThemeExtraTint { ThemeExtraTint(extra: self, tint: tint) }
}

/// An extra at a `SoftTint` strength. Made with `ThemeExtra.<name>.soft(_:)`.
public struct ThemeExtraTint: ShapeStyle, Sendable, Hashable {
    public let extra: ThemeExtra
    public let tint: SoftTint

    public func resolve(in environment: EnvironmentValues) -> Color {
        extra.resolve(in: environment).opacity(tint.opacity)
    }

    /// The tint as a view filling its space, for APIs that take a view.
    public var view: some View { Rectangle().fill(self) }
}

/// The see-through fills: what sits over other content instead of replacing it. Use like a role:
/// `.background(ThemeOverlay.selection, in: shape)`, `ThemeOverlay.scrim.view.ignoresSafeArea()`.
public enum ThemeOverlay: ShapeStyle, Sendable, Hashable, CaseIterable {
    /// A selected row or cell that keeps its content readable: the accent at 18%. Over a card, body text stays
    /// 4.5:1 and secondary text 3:1, so give a selected row's supporting line `ThemeColor.text`.
    case selection
    /// Behind a sheet, palette or drawer the app draws itself: black at 35%.
    case scrim
    /// A floating panel's shadow: black at 40%. `.shadow` takes a `Color`: `theme.color(.shadow)`, or
    /// `ThemeOverlay.shadowColor`, which is the same in every theme.
    case shadow
    /// The shadow of something that sits just above the page (an undo bar, a floating button, a thumbnail): black
    /// at 12%. As a `Color`: `ThemeOverlay.liftColor`.
    case lift
    /// A column or row set apart from its neighbors without a border: a calendar's weekend columns, every other
    /// row of a table. The line color at 45% unless the theme sets its own tint (`SharedTheme.band`: Almanac's is a
    /// warm gold wash), so it shows on the screen ground and on a card. Decoration only: what sits on it keeps its
    /// own role, and the tests hold body and secondary text to their minimums on it.
    case band

    public var opacity: Double {
        switch self {
        case .selection: 0.18
        case .scrim: 0.35
        case .shadow: 0.4
        case .lift: 0.12
        case .band: 0.45
        }
    }

    /// The role the overlay tints with; nil is black.
    public var role: ColorRole? {
        switch self {
        case .selection: .accent
        case .band: .line
        case .scrim, .shadow, .lift: nil
        }
    }

    public func resolve(in environment: EnvironmentValues) -> Color {
        let theme = environment.sharedTheme
        if self == .band, theme.hasOwnBand {
            let tint = theme.bandTint(for: environment.colorScheme)
            return tint.color.color.opacity(tint.opacity)
        }
        return (role.map { ThemeColor($0).resolve(in: environment) } ?? Color.black).opacity(opacity)
    }

    /// The overlay as a view filling its space.
    public var view: some View { Rectangle().fill(self) }

    public static let scrimColor = Color.black.opacity(ThemeOverlay.scrim.opacity)
    public static let shadowColor = Color.black.opacity(ThemeOverlay.shadow.opacity)
    public static let liftColor = Color.black.opacity(ThemeOverlay.lift.opacity)
}

private struct ThemeRoot: ViewModifier {
    let theme: SharedTheme
    func body(content: Content) -> some View {
        // The environment is set last (outermost) so the tint and the ground above resolve against this theme.
        content
            .tint(ThemeColor.accent)                // buttons and links take the tint; a root foregroundStyle would flatten them
            .modifier(ScreenGround())
            .preferredColorScheme(theme.isDarkOnly ? .dark : nil)
            .environment(\.sharedTheme, theme)
    }
}

private struct ListSurface: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    func body(content: Content) -> some View {
        if theme.systemRoles.contains(.background) {
            content
        } else {
            content.scrollContentBackground(.hidden).modifier(ScreenGround())
        }
    }
}

public extension View {
    /// The app's root look: sets the theme for everything below, the accent tint, the screen ground,
    /// and dark mode for a dark-only theme. Call it once, on the window's root view (and on each sheet's root on macOS).
    func sharedTheme(_ theme: SharedTheme) -> some View { modifier(ThemeRoot(theme: theme)) }

    /// The theme for a view that draws its own ground: a widget's root (inside its `containerBackground`), a
    /// toolbar item, a popover. Sets the theme and the accent tint and paints nothing.
    func themeOnly(_ theme: SharedTheme) -> some View { tint(ThemeColor.accent).environment(\.sharedTheme, theme) }

    /// For a `List` or `Form`: the theme's screen ground instead of the system gray. Rows still need
    /// `.listRowBackground(ThemeColor.card.view)`. Under a system theme it changes nothing: the list keeps the
    /// platform's own grounds, and its rows need no background.
    func listSurface() -> some View { modifier(ListSurface()) }

    /// For a scrolling screen that is not a `List`: the theme's screen ground behind it (its ambient gradient and
    /// glow where it has one).
    func screenSurface() -> some View { modifier(ScreenGround()) }

    /// For what sits on the bottom edge over a scrolling screen (a Done button in `.safeAreaInset(edge: .bottom)`):
    /// the bar color down through the home indicator, or, over an ambient ground, the gradient's bottom color fading
    /// in from clear, so the bar melts into the screen instead of standing out as a flat strip. Use it in place of
    /// `.background(.bar)` or `.background(ThemeColor.bar)`.
    func bottomBarSurface() -> some View { modifier(BottomBarGround()) }
}

public extension SharedTheme {
    /// A role as a plain `Color` that follows light and dark on its own. This is what an app's old `Theme` enum
    /// passes through while its screens still expect `Color` (see docs/adopting.md); new code uses `ThemeColor`,
    /// which also follows the theme in the environment.
    func color(_ role: ColorRole) -> Color {
        if systemRoles.contains(role), let system = role.systemColor { return system }
        return adaptive(dark: dark[role], light: light?[role])
    }

    /// One of the theme's own colors as a plain `Color`; magenta if the theme has none by that name.
    func color(extra name: String) -> Color {
        guard let extra = extras[name] else { return RGB(0xFF00FF).color }
        return adaptive(dark: extra.dark, light: isDarkOnly ? nil : extra.light).opacity(extra.opacity)
    }

    /// An overlay as a plain `Color`, for APIs that take one: `.shadow(color: theme.color(.shadow), radius: 24, y: 10)`.
    func color(_ overlay: ThemeOverlay) -> Color {
        if overlay == .band, hasOwnBand {
            let (dark, light) = (bandTint(for: .dark), bandTint(for: .light))
            return adaptive(dark: dark.color, light: isDarkOnly ? nil : light.color, darkOpacity: dark.opacity, lightOpacity: light.opacity)
        }
        return (overlay.role.map { color($0) } ?? Color.black).opacity(overlay.opacity)
    }

    private func adaptive(dark: RGB, light: RGB?, darkOpacity: Double = 1, lightOpacity: Double = 1) -> Color {
        guard let light, light != dark || lightOpacity != darkOpacity else {
            return darkOpacity == 1 ? dark.color : dark.color.opacity(darkOpacity)
        }
        #if os(watchOS)
        return darkOpacity == 1 ? dark.color : dark.color.opacity(darkOpacity)   // the Watch is always dark
        #elseif canImport(UIKit)
        return Color(uiColor: UIColor {
            $0.userInterfaceStyle == .light
                ? light.platformColor.withAlphaComponent(lightOpacity) : dark.platformColor.withAlphaComponent(darkOpacity)
        })
        #else
        return Color(nsColor: NSColor(name: nil) {
            $0.bestMatch(from: [.aqua, .darkAqua]) == .aqua
                ? light.platformColor.withAlphaComponent(lightOpacity) : dark.platformColor.withAlphaComponent(darkOpacity)
        })
        #endif
    }
}

/// A role filling its space; the card role is the glass fill where the theme's cards are glass.
struct RoleFill: View {
    @Environment(\.sharedTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let role: ColorRole

    var body: some View {
        if role == .card, !reduceTransparency, let glass = theme.glass(for: scheme) {
            Rectangle().fill(glass.tint.color.opacity(glass.fill))
        } else {
            Rectangle().fill(ThemeColor(role))
        }
    }
}

/// A role as text on the field color: see `ThemeColor.onField`.
public struct FieldInk: ShapeStyle, Sendable, Hashable {
    public let role: ColorRole

    public func resolve(in environment: EnvironmentValues) -> Color {
        let theme = environment.sharedTheme
        if environment.accessibilityReduceTransparency || theme.glass(for: environment.colorScheme) == nil {
            return ThemeColor(role).resolve(in: environment)
        }
        return theme.fieldInk(role, for: environment.colorScheme).color
    }
}
