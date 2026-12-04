import XCTest
@testable import RestzeitCore

final class GermanTextTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    func testRuleDescriptions() {
        XCTAssertEqual(GermanText.ruleDescription(.once), "Einmalig")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .fixed, interval: 1, unit: .month)), "Monatlich")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .fixed, interval: 1, unit: .day)), "Täglich")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .fixed, interval: 2, unit: .week)), "Alle 2 Wochen")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .fixed, interval: 6, unit: .month)), "Alle 6 Monate")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .afterCompletion, interval: 3, unit: .month)), "3 Monate nach Erledigung")
        XCTAssertEqual(GermanText.ruleDescription(RepeatRule(mode: .afterCompletion, interval: 1, unit: .year)), "1 Jahr nach Erledigung")
        XCTAssertEqual(RepeatRule(mode: .fixed, interval: 0, unit: .day).interval, 1, "Intervall mindestens 1")
    }

    func testDurations() {
        XCTAssertEqual(GermanText.duration(years: 1, months: 2, days: 3, dative: true), "1 Jahr, 2 Monaten und 3 Tagen")
        XCTAssertEqual(GermanText.duration(years: 1, months: 2, days: 3, dative: false), "1 Jahr, 2 Monate und 3 Tage")
        XCTAssertEqual(GermanText.duration(years: 0, months: 1, days: 0, dative: false), "1 Monat")
        XCTAssertEqual(GermanText.duration(years: 2, months: 0, days: 1, dative: true), "2 Jahren und 1 Tag")
        XCTAssertEqual(GermanText.duration(years: 0, months: 0, days: 0, dative: false), "0 Tage")
        XCTAssertEqual(GermanText.weeksAndDays(totalDays: 65), "9 Wochen und 2 Tage")
        XCTAssertEqual(GermanText.weeksAndDays(totalDays: 7), "1 Woche")
        XCTAssertEqual(GermanText.weeksAndDays(totalDays: 3), "3 Tage")
        XCTAssertEqual(GermanText.hoursMinutes(seconds: 3 * 3600 + 20 * 60), "3 Std. 20 Min.")
        XCTAssertEqual(GermanText.hoursMinutes(seconds: 3600), "1 Std.")
        XCTAssertEqual(GermanText.hoursMinutes(seconds: 20), "1 Min.")
    }

    func testPhrases() {
        func task(_ y: Int, _ m: Int, _ d: Int) -> ItemSchedule { ItemSchedule(kind: .task, dueDate: T.date(y, m, d)) }
        XCTAssertEqual(Countdown.phrase(for: task(2026, 12, 3), now: now, calendar: cal), "Heute")
        XCTAssertEqual(Countdown.phrase(for: task(2026, 12, 4), now: now, calendar: cal), "Morgen")
        XCTAssertEqual(Countdown.phrase(for: task(2026, 12, 5), now: now, calendar: cal), "Übermorgen")
        XCTAssertEqual(Countdown.phrase(for: task(2026, 12, 8), now: now, calendar: cal), "In 5 Tagen")
        XCTAssertEqual(Countdown.phrase(for: task(2026, 12, 2), now: now, calendar: cal), "Seit gestern überfällig")
        XCTAssertEqual(Countdown.phrase(for: task(2028, 1, 7), now: now, calendar: cal), "In 400 Tagen")
        XCTAssertEqual(Countdown.phrase(for: task(2028, 1, 7), now: now, calendar: cal, style: .detailed),
                       "In 1 Jahr, 1 Monat und 4 Tagen")
        XCTAssertEqual(Countdown.phrase(for: task(2026, 10, 1), now: now, calendar: cal, style: .detailed),
                       "Seit 2 Monaten und 2 Tagen überfällig")

        let event = ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 2))
        XCTAssertEqual(Countdown.phrase(for: event, now: now, calendar: cal), "Gestern")
        XCTAssertEqual(Countdown.badge(for: task(2026, 12, 4), now: now, calendar: cal), CountdownBadgeText(value: "1", unit: "Tag"))
    }

    func testBreakdown() {
        let task = ItemSchedule(kind: .task, dueDate: T.date(2027, 2, 6))
        XCTAssertEqual(Countdown.breakdown(for: task, now: now, calendar: cal), "2 Monate und 3 Tage · 9 Wochen und 2 Tage")
        XCTAssertNil(Countdown.breakdown(for: ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 6)), now: now, calendar: cal))
    }

    func testDateTexts() {
        let dates = DateText(calendar: cal, locale: T.locale)
        let date = T.date(2026, 12, 15, 18, 30)
        XCTAssertEqual(dates.numeric(date), "15.12.2026")
        XCTAssertEqual(dates.numericTime(date), "18:30")
        XCTAssertEqual(dates.time(date), "18:30")
        XCTAssertTrue(dates.short(date).contains("15"), dates.short(date))
        XCTAssertTrue(dates.short(date).contains("Dez"), dates.short(date))
        XCTAssertTrue(dates.medium(date).contains("2026"), dates.medium(date))
    }
}
