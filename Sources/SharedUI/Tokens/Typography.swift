import SwiftUI

/// What a piece of text is. Each role is a Dynamic Type text style, so it grows with the reader's text size.
public enum TextRole: String, CaseIterable, Sendable {
    case display        // one per screen at most: "Workout saved"
    case title          // screen and sheet titles drawn in content
    case headline       // card and row titles
    case body           // reading text
    case secondary      // supporting lines under a title
    case footnote       // explanations under a control
    case caption        // metadata: dates, counts
    case columnHeader   // a table's column names: semibold caption, not capitals
    case label          // small capitals over a group: "NEW RECORDS"
    case figureSmall    // small numbers and ids beside text: "4 open / 7" (caption size, tabular digits)
    case figure         // numbers that change: weights, money, timers (tabular digits)
    case figureMedium   // summary figures: totals in a header ("In / Out / Net")
    case figureLarge    // the one big number on a screen

    public var style: Font.TextStyle {
        switch self {
        case .display: .largeTitle
        case .title: .title2
        case .headline: .headline
        case .body: .body
        case .secondary: .subheadline
        case .footnote: .footnote
        case .caption, .columnHeader: .caption
        case .label: .caption2
        case .figureSmall: .caption
        case .figure: .body
        case .figureMedium: .title3
        case .figureLarge: .title
        }
    }

    public var weight: Font.Weight {
        switch self {
        case .display: .bold
        case .title, .headline, .columnHeader, .label, .figureMedium, .figureLarge: .semibold
        default: .regular
        }
    }

    /// Titles take the theme's title design (serif for some apps).
    var usesTitleDesign: Bool { self == .display || self == .title }

    /// Figures take the theme's figure design (rounded for some apps) and tabular digits. Everything else stays in the system face.
    public var isFigure: Bool { self == .figureSmall || self == .figure || self == .figureMedium || self == .figureLarge }
}

extension TextRole {
    /// The font design this role takes under `theme`.
    public func design(in theme: SharedTheme) -> Font.Design {
        if usesTitleDesign { return theme.titleDesign.font }
        if isFigure { return theme.figureDesign.font }
        return .default
    }
}

private struct TextRoleModifier: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    let role: TextRole

    func body(content: Content) -> some View {
        let font = Font.system(role.style, design: role.design(in: theme), weight: role.weight)
        if role == .label {
            content.font(font).textCase(.uppercase).tracking(1.2)
        } else {
            content.font(role.isFigure ? font.monospacedDigit() : font)
        }
    }
}

public extension View {
    /// Sets the font for a text role. Color is separate: `.foregroundStyle(ThemeColor.dim)`.
    func textRole(_ role: TextRole) -> some View { modifier(TextRoleModifier(role: role)) }
}

#Preview("Text roles") {
    ScrollView {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(TextRole.allCases, id: \.self) { role in
                Text(role.isFigure ? "1,234.50" : role.rawValue.capitalized)
                    .textRole(role)
                    .foregroundStyle(ThemeColor.text)
            }
        }
        .padding(Space.l)
    }
    .sharedTheme(.coinbox)
}
