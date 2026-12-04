import XCTest
@testable import RestzeitCore

final class StatisticsTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    func item(_ schedule: ItemSchedule, category: UUID? = nil, completions: [StatsCompletion] = []) -> StatsItem {
        StatsItem(id: UUID(), title: "Eintrag", categoryID: category, schedule: schedule, completions: completions)
    }

    func testSummary() {
        let home = UUID()
        let items = [
            item(ItemSchedule(kind: .task, dueDate: T.date(2026, 11, 30)), category: home),        // überfällig
            item(ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 3)), category: home),         // heute
            item(ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 8))),                         // in 5 Tagen
            item(ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 6))),                        // Ereignis
            item(ItemSchedule(kind: .event, dueDate: T.date(2026, 11, 1))),                        // vergangen
            item(ItemSchedule(kind: .task, dueDate: T.date(2026, 11, 1), isCompleted: true),       // erledigt
                 completions: [
                    StatsCompletion(completedAt: T.date(2026, 11, 1), dueDate: T.date(2026, 11, 1)),
                    StatsCompletion(completedAt: T.date(2026, 11, 20), dueDate: T.date(2026, 11, 17)),
                    StatsCompletion(completedAt: T.date(2026, 10, 10), dueDate: T.date(2026, 10, 12)),
                    StatsCompletion(completedAt: T.date(2026, 11, 25), dueDate: T.date(2026, 11, 25), wasSkipped: true)
                 ])
        ]
        let summary = StatisticsEngine.summary(items: items, now: now, calendar: cal)
        XCTAssertEqual(summary.openTasks, 3)
        XCTAssertEqual(summary.overdueTasks, 1)
        XCTAssertEqual(summary.dueToday, 1)
        XCTAssertEqual(summary.dueNext7Days, 2)
        XCTAssertEqual(summary.upcomingEvents, 1)
        XCTAssertEqual(summary.completedLast30Days, 1, "nur die Erledigung vom 20.11.")
        XCTAssertEqual(summary.onTimeRate!, 2.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(summary.averageDelayDays!, 3, accuracy: 0.0001)

        let months = StatisticsEngine.completionsPerMonth(items: items, now: now, months: 3, calendar: cal)
        XCTAssertEqual(months.map(\.onTime), [1, 1, 0])
        XCTAssertEqual(months.map(\.late), [0, 1, 0])
        XCTAssertEqual(T.ymd(months[0].monthStart), "2026-10-01")

        let shares = StatisticsEngine.categoryShares(items: items, now: now, calendar: cal)
        XCTAssertEqual(shares.first?.categoryID, home)
        XCTAssertEqual(shares.first?.count, 2)
        XCTAssertEqual(shares.reduce(0) { $0 + $1.count }, 4)
    }

    func testUpcomingPerWeekCountsRepetitions() {
        let weekly = item(ItemSchedule(
            kind: .event, dueDate: T.date(2026, 11, 2),
            rule: RepeatRule(mode: .fixed, interval: 1, unit: .week)
        ))
        let task = item(ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 9)))
        let weeks = StatisticsEngine.upcomingPerWeek(items: [weekly, task], now: now, weeks: 3, calendar: cal)
        XCTAssertEqual(weeks.count, 3)
        XCTAssertEqual(T.ymd(weeks[0].weekStart), "2026-11-30")
        // Woche 1: Montag 30.11. liegt vor heute → kein Ereignis mehr in dieser Woche.
        XCTAssertEqual(weeks[0].events, 0)
        XCTAssertEqual(weeks[1].events, 1)
        XCTAssertEqual(weeks[1].tasks, 1)
        XCTAssertEqual(weeks[2].events, 1)
    }

    func testFrequentlyLate() {
        let late = StatsItem(id: UUID(), title: "Steuer", categoryID: nil,
                             schedule: ItemSchedule(kind: .task, dueDate: now),
                             completions: [
                                StatsCompletion(completedAt: T.date(2026, 5, 10), dueDate: T.date(2026, 5, 1)),
                                StatsCompletion(completedAt: T.date(2025, 5, 3), dueDate: T.date(2025, 5, 1))
                             ])
        let result = StatisticsEngine.frequentlyLate(items: [late], calendar: cal)
        XCTAssertEqual(result.first?.lateCount, 2)
        XCTAssertEqual(result.first!.averageDelayDays, 5.5, accuracy: 0.001)
    }
}

final class ReminderPlannerTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    func testAllDayTaskWithOffsetsAndOverdueNudge() {
        let id = UUID()
        let input = ReminderInputItem(
            id: id, title: "Wasserfilter",
            schedule: ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 13)),
            offsetsMinutes: [0, 1440, 1440]
        )
        let plan = ReminderPlanner.plan(items: [input], settings: ReminderSettings(), now: now, calendar: cal)
        XCTAssertEqual(plan.count, 3)
        XCTAssertEqual(plan.map { T.ymd($0.fireDate) }, ["2026-12-12", "2026-12-13", "2026-12-14"])
        XCTAssertTrue(plan.allSatisfy { T.components($0.fireDate).hour == 9 })
        XCTAssertTrue(plan[0].body.hasPrefix("Morgen fällig"), plan[0].body)
        XCTAssertEqual(plan[1].body, "Heute fällig")
        XCTAssertEqual(plan[2].kind, .overdue)
        XCTAssertEqual(plan[2].body, "Seit gestern überfällig – noch offen.")
    }

    func testOverdueTaskGetsNudgeAtNextDefaultTime() {
        let input = ReminderInputItem(
            id: UUID(), title: "Rauchmelder",
            schedule: ItemSchedule(kind: .task, dueDate: T.date(2026, 11, 28)),
            offsetsMinutes: [0]
        )
        let plan = ReminderPlanner.plan(items: [input], settings: ReminderSettings(), now: now, calendar: cal)
        XCTAssertEqual(plan.count, 1)
        XCTAssertEqual(T.ymd(plan[0].fireDate), "2026-12-04", "heute 9:00 ist bereits vorbei")
        XCTAssertEqual(plan[0].body, "Seit 6 Tagen überfällig – noch offen.")
    }

    func testRecurringEventAndTimedReminders() {
        let birthday = ReminderInputItem(
            id: UUID(), title: "Geburtstag",
            schedule: ItemSchedule(kind: .event, dueDate: T.date(1990, 12, 10), rule: RepeatRule(mode: .fixed, interval: 1, unit: .year)),
            offsetsMinutes: [0]
        )
        let meeting = ReminderInputItem(
            id: UUID(), title: "Konzert",
            schedule: ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 3, 19, 30), isAllDay: false),
            offsetsMinutes: [30, 0]
        )
        let plan = ReminderPlanner.plan(items: [birthday, meeting], settings: ReminderSettings(), now: now, calendar: cal)
        XCTAssertEqual(plan.filter { $0.title == "Geburtstag" }.map { T.ymd($0.fireDate) }, ["2026-12-10", "2027-12-10", "2028-12-10"])
        let concert = plan.filter { $0.title == "Konzert" }
        XCTAssertEqual(concert.map(\.body), ["In 30 Min.", "Jetzt"])
    }

    func testLimitAndSummary() {
        var items: [ReminderInputItem] = []
        for day in 1...40 {
            items.append(ReminderInputItem(
                id: UUID(), title: "Aufgabe \(day)",
                schedule: ItemSchedule(kind: .task, dueDate: cal.date(byAdding: .day, value: day, to: T.date(2026, 12, 3))!),
                offsetsMinutes: [0, 1440]
            ))
        }
        var settings = ReminderSettings()
        settings.dailySummary = true
        settings.maxNotifications = 20
        let plan = ReminderPlanner.plan(items: items, settings: settings, now: now, calendar: cal)
        XCTAssertEqual(plan.count, 20)
        XCTAssertEqual(plan, plan.sorted { $0.fireDate < $1.fireDate })
        let summary = plan.first { $0.kind == .summary }
        XCTAssertNotNil(summary)
        XCTAssertEqual(summary?.title, "1 Eintrag steht an")
        XCTAssertEqual(summary?.body, "Heute: Aufgabe 1")
    }
}

final class WidgetSnapshotTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    func widgetItem(_ title: String, _ schedule: ItemSchedule, pinned: Bool = false) -> WidgetItem {
        WidgetItem(id: UUID(), title: title, symbolName: "star", colorHex: "#FF0000", categoryID: nil, isPinned: pinned, schedule: schedule)
    }

    func testPendingCompletionIsApplied() throws {
        let filter = widgetItem("Filter", ItemSchedule(
            kind: .task, dueDate: T.date(2026, 11, 20),
            rule: RepeatRule(mode: .afterCompletion, interval: 2, unit: .month)
        ))
        let snapshot = WidgetSnapshot(generatedAt: now, countdownStyle: .days, items: [filter], categories: [])
        let updated = snapshot.applying([PendingAction(itemID: filter.id, kind: .complete, date: now)], calendar: cal)
        XCTAssertEqual(T.ymd(updated.items[0].schedule.dueDate), "2027-02-03")

        let data = try updated.encoded()
        XCTAssertEqual(try WidgetSnapshot.decode(data), updated)

        let actions = [PendingAction(itemID: filter.id, kind: .skip, date: now)]
        XCTAssertEqual(PendingAction.decode(try PendingAction.encode(actions)), actions)
        XCTAssertEqual(PendingAction.decode(Data("kaputt".utf8)), [])
    }

    func testUpcomingOrderAndDefaultItem() {
        let overdue = widgetItem("Überfällig", ItemSchedule(kind: .task, dueDate: T.date(2026, 11, 30)))
        let soon = widgetItem("Bald", ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 5)))
        let later = widgetItem("Später", ItemSchedule(kind: .task, dueDate: T.date(2027, 1, 5)), pinned: true)
        let past = widgetItem("Vorbei", ItemSchedule(kind: .event, dueDate: T.date(2026, 11, 5)))
        let snapshot = WidgetSnapshot(generatedAt: now, countdownStyle: .days, items: [later, past, soon, overdue], categories: [])

        XCTAssertEqual(snapshot.upcoming(now: now, calendar: cal).map(\.title), ["Überfällig", "Bald", "Später"])
        XCTAssertEqual(snapshot.upcoming(now: now, calendar: cal, filter: .events).map(\.title), ["Bald"])
        XCTAssertEqual(snapshot.defaultItem(now: now, calendar: cal)?.title, "Später")
    }

    func testTimelineRefreshDates() {
        let timed = widgetItem("Termin", ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 3, 15), isAllDay: false))
        let dates = WidgetTimelinePlanner.refreshDates(for: [timed], now: now, calendar: cal, days: 2)
        XCTAssertEqual(dates.count, 4)
        XCTAssertEqual(dates.first, now)
        XCTAssertEqual(T.components(dates[1]).hour, 15)
        XCTAssertEqual(T.ymd(dates[2]), "2026-12-04")
        XCTAssertEqual(T.components(dates[2]).hour, 0)
    }
}
