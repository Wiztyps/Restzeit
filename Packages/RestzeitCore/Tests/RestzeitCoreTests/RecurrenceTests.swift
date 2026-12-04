import XCTest
@testable import RestzeitCore

final class RecurrenceTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport

    func testMonthlyFromMonthEndDoesNotDrift() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .month)
        let anchor = T.date(2026, 1, 31)
        XCTAssertEqual(T.ymd(Recurrence.occurrence(1, anchor: anchor, rule: rule, calendar: cal)), "2026-02-28")
        XCTAssertEqual(T.ymd(Recurrence.occurrence(2, anchor: anchor, rule: rule, calendar: cal)), "2026-03-31")
        XCTAssertEqual(T.ymd(Recurrence.occurrence(3, anchor: anchor, rule: rule, calendar: cal)), "2026-04-30")
    }

    func testYearlyLeapDay() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .year)
        let anchor = T.date(2024, 2, 29)
        XCTAssertEqual(T.ymd(Recurrence.occurrence(1, anchor: anchor, rule: rule, calendar: cal)), "2025-02-28")
        XCTAssertEqual(T.ymd(Recurrence.occurrence(4, anchor: anchor, rule: rule, calendar: cal)), "2028-02-29")
    }

    func testFirstOccurrenceOnOrAfterAndAfter() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .month)
        let anchor = T.date(2026, 1, 1)
        XCTAssertEqual(T.ymd(Recurrence.firstOccurrence(onOrAfter: T.date(2026, 3, 1), anchor: anchor, rule: rule, calendar: cal)), "2026-03-01")
        XCTAssertEqual(T.ymd(Recurrence.firstOccurrence(onOrAfter: T.date(2026, 3, 1, 13), anchor: anchor, rule: rule, calendar: cal)), "2026-04-01")
        XCTAssertEqual(T.ymd(Recurrence.firstOccurrence(after: T.date(2026, 3, 1), anchor: anchor, rule: rule, calendar: cal)), "2026-04-01")
    }

    func testReferenceBeforeAnchorReturnsAnchor() {
        let rule = RepeatRule(mode: .fixed, interval: 2, unit: .week)
        let anchor = T.date(2027, 1, 4)
        XCTAssertEqual(Recurrence.firstOccurrence(onOrAfter: T.date(2026, 1, 1), anchor: anchor, rule: rule, calendar: cal), anchor)
    }

    func testEveryTwoWeeks() {
        let rule = RepeatRule(mode: .fixed, interval: 2, unit: .week)
        let anchor = T.date(2026, 1, 5)
        let next = Recurrence.firstOccurrence(onOrAfter: T.date(2026, 1, 20), anchor: anchor, rule: rule, calendar: cal)
        XCTAssertEqual(T.ymd(next), "2026-02-02")
    }

    func testDaylightSavingKeepsWallClockTime() {
        // In Deutschland beginnt die Sommerzeit am 29.03.2026.
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .day)
        let anchor = T.date(2026, 3, 28, 10, 0)
        let next = Recurrence.occurrence(1, anchor: anchor, rule: rule, calendar: cal)
        XCTAssertEqual(T.components(next).day, 29)
        XCTAssertEqual(T.components(next).hour, 10)
        XCTAssertEqual(next.timeIntervalSince(anchor), 23 * 3600)
    }

    func testOccurrencesInRange() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .month)
        let dates = Recurrence.occurrences(
            from: T.date(2026, 3, 1, 0), through: T.date(2026, 5, 31, 23),
            anchor: T.date(2026, 1, 15), rule: rule, calendar: cal
        )
        XCTAssertEqual(dates.map(T.ymd), ["2026-03-15", "2026-04-15", "2026-05-15"])
    }

    func testLongHistoryIsFast() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .day)
        measure {
            let next = Recurrence.firstOccurrence(onOrAfter: T.date(2026, 12, 3, 0), anchor: T.date(1950, 1, 1), rule: rule, calendar: cal)
            XCTAssertEqual(T.ymd(next), "2026-12-03")
        }
    }

    func testIndexOfDate() {
        let rule = RepeatRule(mode: .fixed, interval: 1, unit: .year)
        XCTAssertEqual(Recurrence.index(of: T.date(2027, 5, 12, 8), anchor: T.date(1965, 5, 12), rule: rule, calendar: cal), 62)
        XCTAssertNil(Recurrence.index(of: T.date(2027, 5, 13), anchor: T.date(1965, 5, 12), rule: rule, calendar: cal))
    }
}
