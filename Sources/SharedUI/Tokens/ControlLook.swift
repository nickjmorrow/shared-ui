import SwiftUI

/// How a theme draws its controls: menu chips, dropdowns, the filter bar, sort menus, segmented controls and table
/// chrome. The first of three layers an app restyles them with: this token (set once in the theme), then a
/// component's own style (`.menuChipStyle(_:)`, `.dropdownStyle(_:)`), then modifiers on one control.
public struct ControlLook: Sendable, Hashable, Codable {
    /// The outline of a chip, a dropdown's button and a segmented control.
    public enum Shape: String, Sendable, Hashable, CaseIterable, Codable {
        /// Fully round ends.
        case capsule
        /// `Radius.control` corners: controls beside square things, a system-look app.
        case rounded
        /// `Radius.xs` corners: a ledger or a terminal.
        case square

        /// The corner radius for a control `height` tall.
        public func radius(height: CGFloat) -> CGFloat {
            switch self {
            case .capsule: height / 2
            // Well under half the height: near it, a stroked rounded rectangle draws notched ends on the Mac (as a
            // continuous capsule does, 0.6.7), and the control would read as a capsule anyway.
            case .rounded: min(Radius.control, (height * 0.3).rounded())
            case .square: Radius.xs
            }
        }
    }

    /// How tall controls draw. Every tappable control keeps a 44 pt target on iPhone whatever it draws.
    public enum Density: String, Sendable, Hashable, CaseIterable, Codable {
        case compact, regular, roomy

        /// The drawn height of a chip or dropdown button on iPhone and iPad.
        public var height: CGFloat {
            switch self {
            case .compact: 28
            case .regular: 32
            case .roomy: 36
            }
        }

        /// The drawn height on the Mac, where controls sit in denser chrome.
        public var macHeight: CGFloat {
            switch self {
            case .compact: 22
            case .regular: 28
            case .roomy: 32
            }
        }

        /// Space between the text and the control's sides.
        public var horizontalPadding: CGFloat { self == .compact ? Space.s + Space.xxs : Space.m }

        /// A table's row height on the Mac.
        public var tableRowHeight: CGFloat {
            switch self {
            case .compact: 24
            case .regular: 28
            case .roomy: 34
            }
        }
    }

    /// How a control that is on (a filter in use, the chosen segment) shows it.
    public enum Active: String, Sendable, Hashable, CaseIterable, Codable {
        /// An accent fill with an `onAccent` label.
        case solid
        /// The accent at 18% behind an accent label.
        case soft
        /// The soft fill with a 1 pt accent outline.
        case outlined
        /// No fill: an accent label with a 2 pt accent line under it.
        case underline
    }

    /// How a control that is off draws its ground.
    public enum Resting: String, Sendable, Hashable, CaseIterable, Codable {
        /// The field color.
        case filled
        /// A 1 pt line-colored outline on no fill: off controls recede.
        case outlined
        /// Nothing until pressed: text-only controls in a toolbar.
        case plain
    }

    /// The symbol that says a control opens a menu.
    public enum Indicator: String, Sendable, Hashable, CaseIterable, Codable {
        /// "chevron.down": a pull-down.
        case chevron
        /// "chevron.up.chevron.down": a pop-up that picks one value, as the system draws it.
        case upDown
        /// No symbol: the shape alone says it.
        case none

        public var systemImage: String? {
            switch self {
            case .chevron: "chevron.down"
            case .upDown: "chevron.up.chevron.down"
            case .none: nil
            }
        }
    }

    public var shape: Shape
    public var density: Density
    public var active: Active
    public var resting: Resting
    public var indicator: Indicator
    /// A table's alternate rows in the band tint (`ThemeOverlay.band`).
    public var tableStripes: Bool

    public init(shape: Shape = .capsule, density: Density = .regular, active: Active = .solid, resting: Resting = .filled,
                indicator: Indicator = .chevron, tableStripes: Bool = true) {
        self.shape = shape
        self.density = density
        self.active = active
        self.resting = resting
        self.indicator = indicator
        self.tableStripes = tableStripes
    }

    /// What every theme draws unless it says otherwise: capsules, regular density, a solid accent when on, the field
    /// color when off, a down chevron.
    public static let standard = ControlLook()

    /// The radius for a control in this look at `height`.
    public func radius(height: CGFloat) -> CGFloat { shape.radius(height: height) }

    /// The drawn height on this platform.
    public var height: CGFloat {
        #if os(macOS)
        density.macHeight
        #else
        density.height
        #endif
    }
}

/// The outline every control in a look draws: a capsule, or a rounded rectangle with the look's radius.
public struct ControlShape: InsettableShape {
    public var look: ControlLook.Shape
    var inset: CGFloat = 0

    public init(_ look: ControlLook.Shape) { self.look = look }

    public func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        switch look {
        // Circular, not continuous: a stroked continuous capsule draws notched ends on the Mac (0.6.7).
        case .capsule: return Capsule(style: .circular).path(in: rect)
        case .rounded, .square:
            return RoundedRectangle(cornerRadius: look.radius(height: rect.height + inset * 2), style: .continuous).path(in: rect)
        }
    }

    public func inset(by amount: CGFloat) -> ControlShape {
        var shape = self
        shape.inset += amount
        return shape
    }
}

public extension EnvironmentValues {
    /// The control look in force: the theme's, unless a view below set its own with `.controlLook(_:)`.
    var controlLook: ControlLook {
        get { controlLookOverride ?? sharedTheme.controls }
        set { controlLookOverride = newValue }
    }
}

extension EnvironmentValues {
    @Entry var controlLookOverride: ControlLook?
}

private struct ChangeControlLook: ViewModifier {
    @Environment(\.controlLook) private var look
    let change: @Sendable (inout ControlLook) -> Void

    func body(content: Content) -> some View {
        var changed = look
        change(&changed)
        return content.environment(\.controlLookOverride, changed)
    }
}

public extension View {
    /// Draws the controls below in another look than the theme's: `.controlLook(.init(shape: .rounded))` on one
    /// toolbar. For a whole app, set `controls` in its theme instead.
    func controlLook(_ look: ControlLook) -> some View { environment(\.controlLookOverride, look) }

    /// Changes one part of the controls' look below, keeping the rest of the theme's: `.controlLook { $0.density = .compact }`.
    func controlLook(_ change: @escaping @Sendable (inout ControlLook) -> Void) -> some View {
        modifier(ChangeControlLook(change: change))
    }
}
