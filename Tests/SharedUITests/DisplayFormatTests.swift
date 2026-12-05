import Foundation
import SharedUI
import Testing

struct DisplayFormatTests {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Chicago")!
        return c
    }()

    static let locale = Locale(identifier: "en_US")

    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    static let now = date(2026, 11, 29, 9)

    func day(_ date: Date) -> String { DisplayFormat.day(date, now: Self.now, calendar: Self.calendar, locale: Self.locale) }

    @Test func nearbyDaysHaveNames() {
        #expect(day(Self.date(2026, 11, 29, 23)) == "Today")
        #expect(day(Self.date(2026, 11, 30, 0)) == "Tomorrow")
        #expect(day(Self.date(2026, 11, 28, 1)) == "Yesterday")
    }

    @Test func weekdayGoesFirstOnDatedForms() {
        func day(_ date: Date) -> String { DisplayFormat.day(date, now: Self.now, calendar: Self.calendar, locale: Self.locale, weekday: true) }
        #expect(day(Self.date(2026, 11, 5)) == "Thu, Nov 5")
        #expect(day(Self.date(2025, 11, 5)) == "Wed, Nov 5, 2025")
        #expect(day(Self.date(2026, 11, 30, 0)) == "Tomorrow")
    }

    @Test func otherDaysShowMonthAndDay() {
        #expect(day(Self.date(2026, 11, 5)) == "Nov 5")
        #expect(day(Self.date(2025, 11, 5)) == "Nov 5, 2025")
    }

    @Test(arguments: [(0, "just now"), (9, "just now"), (45, "45 s ago"), (180, "3 min ago"), (7200, "2 h ago"), (4 * 86400, "4 d ago"), (-60, "just now")])
    func ago(_ seconds: Int, _ expected: String) {
        #expect(DisplayFormat.ago(Self.now.addingTimeInterval(-Double(seconds)), now: Self.now) == expected)
    }

    @Test(arguments: [(3900, "1h 5m"), (3600, "1h 0m"), (720, "12m"), (45, "45s"), (0, "0s"), (-5, "0s")])
    func duration(_ seconds: Int, _ expected: String) {
        #expect(DisplayFormat.duration(seconds: seconds) == expected)
    }

    @Test func summaryJoinsNonEmptyParts() {
        #expect(DisplayFormat.summary(["1h 5m", "", "18 sets"]) == "1h 5m · 18 sets")
        #expect(DisplayFormat.summary([]).isEmpty)
    }
}
