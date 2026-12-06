import SwiftUI

/// A note set into a screen: a symbol in the tone's color, a short bold title and a line of explanation, on the
/// tone's 12% tint with a 35% outline and `Radius.control` corners. Optional action ("Retry") and dismiss button.
/// For something the person should know but needn't act on now: "iCloud backup ready", "Budget near limit".
/// A message that comes and goes is a `StatusToast`; one that blocks is an alert.
public struct Notice: View {
    public enum Tone: Sendable, CaseIterable {
        case info, warning, danger, done

        var role: ColorRole {
            switch self {
            case .info: .info
            case .warning: .warning
            case .danger: .danger
            case .done: .done
            }
        }

        var symbol: String {
            switch self {
            case .info: "info.circle"
            case .warning: "exclamationmark.triangle"
            case .danger: "exclamationmark.octagon"
            case .done: "checkmark.circle"
            }
        }
    }

    let title: String
    let message: String?
    let tone: Tone
    let systemImage: String?
    let actionTitle: String?
    let action: (() -> Void)?
    let onDismiss: (() -> Void)?

    public init(_ title: String, message: String? = nil, tone: Tone = .info, systemImage: String? = nil,
                actionTitle: String? = nil, action: (() -> Void)? = nil, onDismiss: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.tone = tone
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
        self.onDismiss = onDismiss
    }

    /// The outline's strength over the tone.
    public static let outlineOpacity = 0.35

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        HStack(alignment: .firstTextBaseline, spacing: Space.m) {
            Image(systemName: systemImage ?? tone.symbol)
                .textRole(.callout, weight: .semibold)
                .foregroundStyle(NoticeInk(role: tone.role, tone: tone.role))
                .accessibilityHidden(true)
            // Wide (a Mac window): the action sits at the end of the text's line. Narrow: under the message.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: Space.m) {
                    words
                    Spacer(minLength: 0)
                    actionButton
                }
                VStack(alignment: .leading, spacing: Space.xxs) {
                    words
                    actionButton
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark").textRole(.caption, weight: .semibold).foregroundStyle(ThemeColor.dim)
                        .frame(width: Target.minimum, height: Target.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(-Space.m)
                .accessibilityLabel("Dismiss")
            }
        }
        .padding(Space.m)
        // The tint over the card color, so a notice floated over other content stays opaque (Almanac).
        .background(ThemeColor(tone.role).soft(.callout), in: shape)
        .background(ThemeColor.card, in: shape)
        .overlay { shape.strokeBorder(ThemeColor(tone.role).opacity(Notice.outlineOpacity), lineWidth: 1).allowsHitTesting(false) }
        .accessibilityElement(children: .combine)
    }
}

private extension Notice {
    var words: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(title).textRole(.footnote, weight: .semibold).foregroundStyle(NoticeInk(role: .text, tone: tone.role))
            if let message { Text(message).textRole(.footnote).foregroundStyle(NoticeInk(role: .dim, tone: tone.role)) }
        }
    }

    @ViewBuilder var actionButton: some View {
        if let actionTitle, let action {
            Button(actionTitle, action: action)
                .textRole(.footnote, weight: .semibold)
                .foregroundStyle(NoticeInk(role: .accent, tone: tone.role))
                .buttonStyle(.plain)
                .frame(minHeight: Target.minimum, alignment: .leading)
                .contentShape(Rectangle())
        }
    }
}

/// Text on a notice's tint: the role, moved toward the text color until it reads at 4.5:1 over the card with the
/// tint on it (`SharedTheme.readable(_:on:)`), as a chip's label is.
struct NoticeInk: ShapeStyle {
    let role: ColorRole
    let tone: ColorRole
    func resolve(in environment: EnvironmentValues) -> Color {
        NoticeInk.resolve(role, tone: tone, swatch: environment.sharedTheme.swatch(for: environment.colorScheme)).color
    }

    /// The darker of the two grounds a notice sits on (the screen and a card), with the tone's tint over it.
    static func resolve(_ role: ColorRole, tone: ColorRole, swatch: Swatch) -> RGB {
        let grounds = [swatch.background, swatch.card].map { swatch[tone].blended(over: $0, opacity: SoftTint.callout.opacity) }
        return grounds.reduce(swatch[role]) { $0.readable(on: $1, toward: swatch.text) }
    }
}

/// A count on the corner of an icon: a capsule in the danger color, at least 18 pt, with the count in bold.
/// `Image(systemName: "bell").badgeCount(3)`. Zero shows nothing; over 99 shows "99+".
public extension View {
    func badgeCount(_ count: Int) -> some View {
        overlay(alignment: .topTrailing) {
            if count > 0 {
                Text(count > 99 ? "99+" : "\(count)")
                    .textRole(.fine, weight: .bold)
                    .monospacedDigit()
                    .foregroundStyle(OnStatus(role: .danger))
                    .padding(.horizontal, Space.xs)
                    .frame(minWidth: BadgeMetrics.size, minHeight: BadgeMetrics.size)
                    .background(ThemeColor.danger, in: Capsule(style: .continuous))
                    .offset(x: Space.xs, y: -Space.xs)
                    .accessibilityLabel("\(count) new")
            }
        }
    }
}

public enum BadgeMetrics {
    public static let size: CGFloat = 18
}

/// How far something has got, as a ring: a line-colored track and an accent arc from the top, clockwise, with an
/// optional label in its middle ("74%"). 68 pt with a 6 pt line by default; beside a title and a line of detail on a
/// card it is the one number of a goal.
public struct ProgressRing<Label: View>: View {
    let fraction: Double
    let tone: Chip.Tone
    let size: CGFloat
    let lineWidth: CGFloat
    let label: Label

    public init(_ fraction: Double, tone: Chip.Tone = .accent, size: CGFloat = ProgressRingMetrics.size,
                lineWidth: CGFloat = ProgressRingMetrics.lineWidth, @ViewBuilder label: () -> Label) {
        self.fraction = fraction
        self.tone = tone
        self.size = size
        self.lineWidth = lineWidth
        self.label = label()
    }

    public var body: some View {
        let clamped = min(max(fraction, 0), 1)
        ZStack {
            Circle().stroke(ThemeColor.line, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(ThemeColor(tone.role), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(Motion.settle, value: clamped)
            label
        }
        .padding(lineWidth / 2)
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityValue(Text(clamped, format: .percent.precision(.fractionLength(0))))
    }
}

public extension ProgressRing where Label == ProgressRingPercent {
    /// A ring with its percentage in the middle.
    init(_ fraction: Double, tone: Chip.Tone = .accent, size: CGFloat = ProgressRingMetrics.size,
         lineWidth: CGFloat = ProgressRingMetrics.lineWidth) {
        self.init(fraction, tone: tone, size: size, lineWidth: lineWidth) { ProgressRingPercent(fraction: fraction) }
    }
}

public enum ProgressRingMetrics {
    public static let size: CGFloat = 68
    public static let lineWidth: CGFloat = 6
}

public struct ProgressRingPercent: View {
    let fraction: Double
    public var body: some View {
        Text(min(max(fraction, 0), 1), format: .percent.precision(.fractionLength(0)))
            .textRole(.figureSecondary, weight: .semibold)
            .foregroundStyle(ThemeColor.text)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }
}

/// A button that is only a symbol: 44 × 44, `Radius.control` corners, on the field color with the symbol in the
/// accent. `prominent: true` is the accent fill with an `onAccent` symbol, for the one add button on a screen.
/// Give it an accessibility label: `Button { } label: { Image(systemName: "plus") }.accessibilityLabel("Add")`.
public struct IconButtonStyle: ButtonStyle {
    public var prominent: Bool
    public init(prominent: Bool = false) { self.prominent = prominent }

    public func makeBody(configuration: Configuration) -> some View { IconButtonBody(configuration: configuration, prominent: prominent) }
}

private struct IconButtonBody: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let configuration: ButtonStyleConfiguration
    let prominent: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        let pressed = configuration.isPressed && isEnabled
        configuration.label
            .textRole(.callout, weight: .semibold)
            .foregroundStyle(!isEnabled ? AnyShapeStyle(ThemeColor.faint)
                : prominent ? AnyShapeStyle(ThemeColor.onAccent)
                : configuration.role == .destructive ? AnyShapeStyle(ThemeColor.danger.onField) : AnyShapeStyle(ThemeColor.accent.onField))
            .frame(width: Target.minimum, height: Target.minimum)
            .background {
                if prominent, isEnabled {
                    shape.fill(pressed ? ThemeColor.accent : ThemeColor.accentBright).overlay { shape.fill(ThemeColor.accent).opacity(pressed ? 0 : 0.5) }
                } else {
                    shape.fill(pressed ? ThemeColor.raised : ThemeColor.field)
                }
            }
            .overlay { if !prominent { shape.strokeBorder(ThemeColor.line, lineWidth: 1).opacity(isEnabled ? 1 : 0.5) } }
            .contentShape(shape)
            .scaleEffect(pressed && !reduceMotion ? Motion.pressScale : 1)
            .animation(Motion.press, value: pressed)
    }
}

public extension ButtonStyle where Self == IconButtonStyle {
    static var icon: IconButtonStyle { IconButtonStyle() }
    static func icon(prominent: Bool) -> IconButtonStyle { IconButtonStyle(prominent: prominent) }
}

/// The top of a sheet that draws its own chrome: Cancel in the dim color at the start, the title in the middle and
/// Done in the accent at the end, 44 pt tall. In a sheet with a `NavigationStack`, use `.sheetActions(…)` on its
/// content instead, which puts the same two buttons in the toolbar.
public struct SheetHeader: View {
    let title: String
    let doneTitle: String
    let doneDisabled: Bool
    let onCancel: () -> Void
    let onDone: () -> Void

    public init(_ title: String, doneTitle: String = "Done", doneDisabled: Bool = false,
                onCancel: @escaping () -> Void, onDone: @escaping () -> Void) {
        self.title = title
        self.doneTitle = doneTitle
        self.doneDisabled = doneDisabled
        self.onCancel = onCancel
        self.onDone = onDone
    }

    public var body: some View {
        ZStack {
            Text(title).textRole(.headline).foregroundStyle(ThemeColor.text).lineLimit(1).padding(.horizontal, Target.minimum * 2)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button(action: onCancel) { SheetHeaderLabel(text: "Cancel", isDone: false, isEnabled: true) }
                Spacer()
                Button(action: onDone) { SheetHeaderLabel(text: doneTitle, isDone: true, isEnabled: !doneDisabled) }
                    .disabled(doneDisabled)
            }
            .buttonStyle(.plain)
        }
        .frame(minHeight: Target.minimum)
        .padding(.horizontal, Space.l)
    }
}

/// Cancel or Done in a `SheetHeader`: at least a 44 pt target.
struct SheetHeaderLabel: View {
    let text: String
    let isDone: Bool
    let isEnabled: Bool
    var body: some View {
        Text(text)
            .textRole(.callout, weight: isDone ? .semibold : .regular)
            .foregroundStyle(!isEnabled ? ThemeColor.faint : isDone ? ThemeColor.accent : ThemeColor.dim)
            .frame(minWidth: Target.minimum, minHeight: Target.minimum, alignment: isDone ? .trailing : .leading)
            .contentShape(Rectangle())
    }
}

public extension View {
    /// Cancel and Done in a sheet's toolbar (`NavigationStack` inside the sheet), Done in the accent and semibold.
    func sheetActions(doneTitle: String = "Done", doneDisabled: Bool = false,
                      onCancel: @escaping () -> Void, onDone: @escaping () -> Void) -> some View {
        toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onCancel).tint(ThemeColor.dim) }
            ToolbarItem(placement: .confirmationAction) {
                Button(doneTitle, action: onDone).fontWeight(.semibold).tint(ThemeColor.accent).disabled(doneDisabled)
            }
        }
    }

    /// Presents a sheet's content on the bar color with `Radius.sheet` corners and the grabber showing, at the given
    /// heights. Call on the sheet's content.
    func themedSheet(detents: Set<PresentationDetent> = [.medium, .large]) -> some View {
        presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(Radius.sheet)
            .presentationBackground(ThemeColor.bar)
    }
}

#Preview("Notice, badge, ring, icon buttons, sheet header") {
    ScrollView {
        VStack(alignment: .leading, spacing: Space.m) {
            Notice("iCloud backup ready", message: "Your recipes and notes sync automatically across iPhone and Mac.")
            Notice("Budget near limit", message: "Dining out has reached 92% of your monthly allowance.", tone: .warning, onDismiss: {})
            Notice("Couldn't sync", message: "Check your connection.", tone: .danger, actionTitle: "Retry", action: {})
            HStack(spacing: Space.l) {
                Button {} label: { Image(systemName: "bell") }.buttonStyle(.icon).badgeCount(3).accessibilityLabel("Alerts")
                Button {} label: { Image(systemName: "tray") }.buttonStyle(.icon).badgeCount(12).accessibilityLabel("Inbox")
                Button {} label: { Image(systemName: "plus") }.buttonStyle(.icon(prominent: true)).accessibilityLabel("Add")
                Button {} label: { Image(systemName: "square.and.arrow.up") }.buttonStyle(.icon).disabled(true).accessibilityLabel("Share")
            }
            Card {
                HStack(spacing: Space.l) {
                    ProgressRing(0.74)
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text("Monthly reading goal").textRole(.headline).foregroundStyle(ThemeColor.text)
                        Text("22 of 30 days completed").textRole(.secondary).foregroundStyle(ThemeColor.dim)
                    }
                }
            }
            VStack(spacing: 0) { SheetHeader("Edit entry", onCancel: {}, onDone: {}) }
                .background(ThemeColor.bar, in: RoundedRectangle(cornerRadius: Radius.sheet, style: .continuous))
        }
        .padding(Space.l)
    }
    .background(ThemeColor.background)
    .sharedTheme(.midnightSun)
}
