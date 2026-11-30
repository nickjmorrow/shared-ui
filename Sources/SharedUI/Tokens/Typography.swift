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
    case label          // small capitals over a group: "NEW RECORDS"
    case figure         // numbers that change: weights, money, timers (tabular digits)
    case figureLarge    // the one big number on a screen

    public var style: Font.TextStyle {
        switch self {
        case .display: .largeTitle
        case .title: .title2
        case .headline: .headline
        case .body: .body
        case .secondary: .subheadline
        case .footnote: .footnote
        case .caption: .caption
        case .label: .caption2
        case .figure: .body
        case .figureLarge: .title
        }
    }

    public var weight: Font.Weight {
        switch self {
        case .display: .bold
        case .title, .headline, .label, .figureLarge: .semibold
        default: .regular
        }
    }

    /// Titles take the theme's title design (serif for some apps); everything else stays in the system face.
    var usesTitleDesign: Bool { self == .display || self == .title }

    var tabularDigits: Bool { self == .figure || self == .figureLarge }
}

private struct TextRoleModifier: ViewModifier {
    @Environment(\.sharedTheme) private var theme
    let role: TextRole

    func body(content: Content) -> some View {
        let design: Font.Design = role.usesTitleDesign ? theme.titleDesign.font : .default
        let font = Font.system(role.style, design: design, weight: role.weight)
        if role == .label {
            content.font(font).textCase(.uppercase).tracking(1.2)
        } else {
            content.font(role.tabularDigits ? font.monospacedDigit() : font)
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
                Text(role == .figure || role == .figureLarge ? "1,234.50" : role.rawValue.capitalized)
                    .textRole(role)
                    .foregroundStyle(ThemeColor.text)
            }
        }
        .padding(Space.l)
    }
    .sharedTheme(.midnightSun)
}
