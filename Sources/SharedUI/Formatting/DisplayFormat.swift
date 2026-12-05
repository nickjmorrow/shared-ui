import Foundation

/// Text for dates and durations, the same in every app. Money, weights and other units stay in the apps.
public enum DisplayFormat {
    /// "Today", "Tomorrow", "Yesterday", else "Nov 5", with the year when it isn't this year: "Nov 5, 2025".
    /// `weekday: true` puts the day's short name first on the dated forms: "Wed, Nov 5".
    public static func day(_ date: Date, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current,
                           weekday: Bool = false) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let next = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: next) { return "Tomorrow" }
        if let prev = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: prev) { return "Yesterday" }
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).month(.abbreviated).day()
        if calendar.component(.year, from: date) != calendar.component(.year, from: now) { style = style.year() }
        if weekday { style = style.weekday(.abbreviated) }
        return date.formatted(style)
    }

    /// "just now", "45 s ago", "3 min ago", "2 h ago", "4 d ago". Dates in the future read "just now".
    public static func ago(_ date: Date, now: Date = .now) -> String {
        let s = Int(now.timeIntervalSince(date))
        if s < 10 { return "just now" }
        if s < 60 { return "\(s) s ago" }
        if s < 3600 { return "\(s / 60) min ago" }
        if s < 86400 { return "\(s / 3600) h ago" }
        return "\(s / 86400) d ago"
    }

    /// "1h 5m", "12m", "45s". Negative durations read as zero.
    public static func duration(seconds: Int) -> String {
        let total = max(0, seconds)
        let h = total / 3600, m = (total % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return m > 0 ? "\(m)m" : "\(total)s"
    }

    /// Parts of a summary joined the one way: "1h 5m · 12,340 lb · 18 sets". Empty parts are dropped.
    public static func summary(_ parts: [String]) -> String { parts.filter { !$0.isEmpty }.joined(separator: " · ") }
}
