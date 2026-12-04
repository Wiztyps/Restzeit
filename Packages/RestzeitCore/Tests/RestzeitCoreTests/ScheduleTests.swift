import XCTest
@testable import RestzeitCore

final class ScheduleTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport

    /// „Heute“ in allen Tests: Donnerstag, 3. Dezember 2026, 10:00 Uhr.
    let now = TestSupport.date(2026, 12, 3, 10)

    func testBirthdayRollsOverAndCountsYears() {
        let birthday = ItemSchedule(
            kind: .event, dueDate: T.date(1965, 5, 12),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .year)
        )
        XCTAssertEqual(T.ymd(birthday.effectiveDueDate(now: now, calendar: cal)), "2027-05-12")
        XCTAssertEqual(birthday.dayDelta(now: now, calendar: cal), 160)
        XCTAssertEqual(birthday.state(now: now, calendar: cal), .upcoming)
        XCTAssertEqual(birthday.yearCount(now: now, calendar: cal), 62)

        let onTheDay = T.date(2027, 5, 12, 8)
        XCTAssertEqual(birthday.state(now: onTheDay, calendar: cal), .today)
        XCTAssertEqual(Countdown.badge(for: birthday, now: onTheDay, calendar: cal), CountdownBadgeText(value: "Heute", unit: ""))
        // Am Tag danach springt der Countdown automatisch auf das nächste Jahr.
        XCTAssertEqual(T.ymd(birthday.effectiveDueDate(now: T.date(2027, 5, 13, 0, 5), calendar: cal)), "2028-05-12")
    }

    func testAfterCompletionTaskStaysOpenAndRestartsFromCompletionDay() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 11, 20),
            rule: RepeatRule(mode: .afterCompletion, interval: 3, unit: .month)
        )
        XCTAssertEqual(task.state(now: now, calendar: cal), .overdue)
        XCTAssertEqual(task.dayDelta(now: now, calendar: cal), -13)
        XCTAssertEqual(Countdown.phrase(for: task, now: now, calendar: cal), "Seit 13 Tagen überfällig")
        XCTAssertEqual(Countdown.badge(for: task, now: now, calendar: cal), CountdownBadgeText(value: "−13", unit: "Tage"))

        let outcome = task.completing(at: now, calendar: cal)
        XCTAssertEqual(T.ymd(outcome.updated.dueDate), "2027-03-03")
        XCTAssertEqual(T.components(outcome.updated.dueDate).hour, 12)
        XCTAssertEqual(outcome.daysLate, 13)
        XCTAssertEqual(T.ymd(outcome.dueDateAtCompletion), "2026-11-20")
        XCTAssertEqual(outcome.updated.lastCompletedAt, now)
        XCTAssertFalse(outcome.updated.isCompleted)
        XCTAssertEqual(outcome.updated.state(now: now, calendar: cal), .upcoming)
    }

    func testFixedTaskFollowsPlanAndCanCatchUp() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 11, 1),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .month),
            anchorDate: T.date(2026, 10, 1)
        )
        XCTAssertEqual(task.missedOccurrences(now: now, calendar: cal), 1)

        let outcome = task.completing(at: now, calendar: cal)
        XCTAssertEqual(T.ymd(outcome.updated.dueDate), "2026-12-01")
        XCTAssertEqual(outcome.updated.state(now: now, calendar: cal), .overdue)

        let caughtUp = task.catchingUp(now: now, calendar: cal)
        XCTAssertEqual(T.ymd(caughtUp.dueDate), "2027-01-01")
        XCTAssertEqual(caughtUp.missedOccurrences(now: now, calendar: cal), 0)
    }

    func testEarlyCompletionOfFixedTaskCoversCurrentDate() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 12, 10),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .month)
        )
        let outcome = task.completing(at: now, calendar: cal)
        XCTAssertEqual(T.ymd(outcome.updated.dueDate), "2027-01-10")
        XCTAssertEqual(outcome.daysLate, 0)
    }

    func testOneTimeTaskCompletionAndReopen() {
        let task = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 24))
        let outcome = task.completing(at: now, calendar: cal)
        XCTAssertTrue(outcome.updated.isCompleted)
        XCTAssertNil(outcome.nextDueDate)
        XCTAssertEqual(outcome.updated.state(now: now, calendar: cal), .completed)
        XCTAssertEqual(Countdown.phrase(for: outcome.updated, now: now, calendar: cal), "Erledigt")
        XCTAssertFalse(outcome.updated.reopened().isCompleted)
    }

    func testPastOneTimeEventCountsUp() {
        let event = ItemSchedule(kind: .event, dueDate: T.date(2026, 11, 30))
        XCTAssertEqual(event.state(now: now, calendar: cal), .past)
        XCTAssertEqual(Countdown.phrase(for: event, now: now, calendar: cal), "Vor 3 Tagen")
        XCTAssertEqual(Countdown.badge(for: event, now: now, calendar: cal), CountdownBadgeText(value: "+3", unit: "Tage"))
        XCTAssertFalse(event.isActive(now: now, calendar: cal))
    }

    func testTimedTaskOverdueOnSameDay() {
        let task = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 3, 8), isAllDay: false)
        XCTAssertEqual(task.state(now: now, calendar: cal), .overdue)
        XCTAssertEqual(Countdown.phrase(for: task, now: now, calendar: cal), "Seit 2 Std. überfällig")
        XCTAssertEqual(Countdown.badge(for: task, now: now, calendar: cal), CountdownBadgeText(value: "Heute", unit: "überfällig"))
    }

    func testTimedEventLaterToday() {
        let event = ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 3, 13, 20), isAllDay: false)
        XCTAssertEqual(event.state(now: now, calendar: cal), .today)
        XCTAssertEqual(Countdown.phrase(for: event, now: now, calendar: cal), "In 3 Std. 20 Min.")
    }

    func testSkipAfterCompletionPushesByOneInterval() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 12, 10),
            rule: RepeatRule(mode: .afterCompletion, interval: 2, unit: .week)
        )
        XCTAssertEqual(T.ymd(task.skipping(calendar: cal)!.dueDate), "2026-12-24")
        XCTAssertNil(ItemSchedule(kind: .task, dueDate: now).skipping(calendar: cal))
    }

    func testPostponeKeepsFixedPlan() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 12, 1),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .month),
            anchorDate: T.date(2026, 10, 1)
        )
        let postponed = task.postponed(to: T.date(2026, 12, 5, 18), calendar: cal)
        XCTAssertEqual(T.components(postponed.dueDate).hour, 12, "ganztägig → 12:00 Uhr")
        XCTAssertEqual(T.ymd(postponed.completing(at: now, calendar: cal).updated.dueDate), "2027-01-01")
    }

    func testProgressAfterCompletion() {
        let task = ItemSchedule(
            kind: .task, dueDate: T.date(2027, 1, 3),
            rule: RepeatRule(mode: .afterCompletion, interval: 3, unit: .month),
            lastCompletedAt: T.date(2026, 10, 3)
        )
        let progress = try! XCTUnwrap(task.progress(now: now, calendar: cal))
        XCTAssertEqual(progress, 61.0 / 92.0, accuracy: 0.01)
    }

    func testUpcomingDatesAndCompletionPreview() {
        let monthly = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 12, 15),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .month)
        )
        XCTAssertEqual(monthly.upcomingDates(count: 3, now: now, calendar: cal).map(T.ymd), ["2026-12-15", "2027-01-15", "2027-02-15"])

        let flexible = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 12, 15),
            rule: RepeatRule(mode: .afterCompletion, interval: 6, unit: .month)
        )
        XCTAssertEqual(T.ymd(flexible.nextDueIfCompleted(at: now, calendar: cal)!), "2027-06-03")
    }

    func testOccurrencesInMonthForEventsAndTasks() {
        let december = DateInterval(start: T.date(2026, 12, 1, 0), end: T.date(2026, 12, 31, 23, 59))
        let weeklyEvent = ItemSchedule(
            kind: .event, dueDate: T.date(2026, 11, 2),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .week)
        )
        XCTAssertEqual(weeklyEvent.occurrences(in: december, now: now, calendar: cal).map(T.ymd),
                       ["2026-12-07", "2026-12-14", "2026-12-21", "2026-12-28"])

        let overdueWeeklyTask = ItemSchedule(
            kind: .task, dueDate: T.date(2026, 11, 30),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .week)
        )
        XCTAssertEqual(overdueWeeklyTask.occurrences(in: december, now: now, calendar: cal).map(T.ymd),
                       ["2026-12-07", "2026-12-14", "2026-12-21", "2026-12-28"])
    }

    func testEventWithAfterCompletionIsTreatedAsFixed() {
        let event = ItemSchedule(
            kind: .event, dueDate: T.date(2026, 1, 3),
            rule: RepeatRule(mode: .afterCompletion, interval: 1, unit: .month)
        )
        XCTAssertEqual(T.ymd(event.effectiveDueDate(now: now, calendar: cal)), "2026-12-03")
        XCTAssertEqual(event.state(now: now, calendar: cal), .today)
    }
}
