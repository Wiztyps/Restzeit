import XCTest
@testable import RestzeitCore

/// Tagesliste im Kalender.
final class AgendaTests: XCTestCase {
    private typealias T = TestSupport
    private let cal = TestSupport.calendar
    private let now = TestSupport.date(2026, 12, 22, 14, 30)

    private func event(_ title: String, _ start: Date, _ end: Date, allDay: Bool = false) -> AgendaItem {
        AgendaItem(eventID: title, title: title, start: start, end: end, isAllDay: allDay, calendar: cal)
    }

    private func entry(_ schedule: ItemSchedule, minutes: Int = 0, in interval: DateInterval) -> [AgendaItem] {
        AgendaPlanner.items(id: UUID(), title: "Eintrag", schedule: schedule, durationMinutes: minutes, in: interval, now: now, calendar: cal)
    }

    func testIntervalIncludesTheLastDay() {
        let interval = AgendaPlanner.interval(from: now, days: 30, calendar: cal)
        XCTAssertEqual(interval.start, T.date(2026, 12, 22, 0))
        XCTAssertTrue(interval.contains(T.date(2027, 1, 21, 23, 59)))
        XCTAssertFalse(interval.contains(T.date(2027, 1, 22, 0)))
    }

    func testDaysAreSortedAndEmptyOnesLeftOut() {
        let interval = AgendaPlanner.interval(from: now, days: 30, calendar: cal)
        let days = AgendaPlanner.days([
            event("Konzert", T.date(2026, 12, 31, 20), T.date(2026, 12, 31, 22)),
            event("Weihnachtsfeier", T.date(2026, 12, 22, 17), T.date(2026, 12, 22, 19, 30)),
            event("Zahnarzt", T.date(2026, 12, 22, 10, 30), T.date(2026, 12, 22, 11, 15)),
            event("Ferien", T.date(2026, 12, 22, 0), T.date(2026, 12, 22, 23, 59), allDay: true),
            event("Zu spät", T.date(2027, 2, 1, 9), T.date(2027, 2, 1, 10)),
            AgendaItem(source: .completion(UUID()), title: "Müll", start: T.date(2026, 12, 22, 8), end: T.date(2026, 12, 22, 8), isAllDay: false)
        ], in: interval, calendar: cal)
        XCTAssertEqual(days.map { T.ymd($0.date) }, ["2026-12-22", "2026-12-31"])
        XCTAssertEqual(days[0].slots.map(\.item.title), ["Ferien", "Zahnarzt", "Weihnachtsfeier", "Müll"], "Erledigtes am Ende")
        XCTAssertEqual(days[0].slots[0].time, .allDay)
        XCTAssertNil(days[0].slots[0].lastDay)
        XCTAssertEqual(days[0].slots[1].time, .from(T.date(2026, 12, 22, 10, 30), to: T.date(2026, 12, 22, 11, 15)))
    }

    /// Im Monat steht Mehrtägiges an jedem Tag, in der Liste nur einmal.
    func testEventsOverSeveralDays() {
        let interval = AgendaPlanner.interval(from: now, days: 30, calendar: cal)
        let holiday = event("Urlaub", T.date(2026, 12, 20, 0), T.date(2026, 12, 24, 23, 59), allDay: true)
        let everyDay = AgendaPlanner.days([holiday], in: interval, calendar: cal)
        XCTAssertEqual(everyDay.map { T.ymd($0.date) }, ["2026-12-22", "2026-12-23", "2026-12-24"], "läuft schon seit zwei Tagen")
        XCTAssertEqual(everyDay.first?.slots.first?.lastDay.map(T.ymd), "2026-12-24")
        XCTAssertEqual(AgendaPlanner.days([holiday], in: interval, once: true, calendar: cal).map { T.ymd($0.date) }, ["2026-12-22"])
        XCTAssertEqual(Set(everyDay.flatMap(\.slots).map(\.id)).count, 3, "jede Zeile hat eine eigene Kennung")

        // Manche Kalender beenden Ganztägiges um 0 Uhr am Folgetag.
        let single = event("Feiertag", T.date(2026, 12, 25, 0), T.date(2026, 12, 26, 0), allDay: true)
        XCTAssertEqual(AgendaPlanner.days([single], in: interval, calendar: cal).count, 1)
    }

    func testOvernight() {
        let interval = AgendaPlanner.interval(from: now, days: 30, calendar: cal)
        let party = AgendaPlanner.days([event("Silvester", T.date(2026, 12, 31, 20), T.date(2027, 1, 1, 2))], in: interval, calendar: cal)
        XCTAssertEqual(party.map { $0.slots[0].time }, [.from(T.date(2026, 12, 31, 20), to: nil), .until(T.date(2027, 1, 1, 2))])
        let film = AgendaPlanner.days([event("Kino", T.date(2026, 12, 30, 22), T.date(2026, 12, 31, 0))], in: interval, calendar: cal)
        XCTAssertEqual(film.map { $0.slots[0].time }, [.from(T.date(2026, 12, 30, 22), to: T.date(2026, 12, 31, 0))])
        let trip = AgendaPlanner.days([event("Fahrt", T.date(2026, 12, 27, 18), T.date(2026, 12, 29, 12))], in: interval, calendar: cal)
        XCTAssertEqual(trip.map { $0.slots[0].time }, [.from(T.date(2026, 12, 27, 18), to: nil), .allDay, .until(T.date(2026, 12, 29, 12))])
    }

    func testRepeatingEntriesFillTheWholeInterval() {
        let year = AgendaPlanner.interval(from: now, days: 365, calendar: cal)
        let daily = ItemSchedule(kind: .event, dueDate: T.date(2026, 11, 1, 9), isAllDay: false, rule: RepeatRule(mode: .fixed, interval: 1, unit: .day))
        let days = AgendaPlanner.days(entry(daily, minutes: 15, in: year), in: year, calendar: cal)
        XCTAssertEqual(days.count, 366, "heute und 365 weitere Tage")
        // Auch über die Zeitumstellung bleibt es bei 9 Uhr.
        XCTAssertTrue(days.allSatisfy { if case .from(let start, _) = $0.slots[0].time { return cal.component(.hour, from: start) == 9 } else { return false } })

        let weekly = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 22), rule: RepeatRule(mode: .fixed, interval: 1, unit: .week))
        let month = AgendaPlanner.interval(from: now, days: 30, calendar: cal)
        XCTAssertEqual(AgendaPlanner.days(entry(weekly, in: month), in: month, calendar: cal).map { T.ymd($0.date) },
                       ["2026-12-22", "2026-12-29", "2027-01-05", "2027-01-12", "2027-01-19"])
    }

    /// Ein eigener Eintrag, der vor dem gewählten Tag begonnen hat, fehlt nicht.
    func testRunningEntries() {
        let interval = AgendaPlanner.interval(from: now, days: 7, calendar: cal)
        let holiday = entry(ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 20)), minutes: 5 * 1440, in: interval)
        XCTAssertEqual(AgendaPlanner.days(holiday, in: interval, calendar: cal).map { T.ymd($0.date) }, ["2026-12-22", "2026-12-23", "2026-12-24"])
        let over = entry(ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 20)), minutes: 2 * 1440, in: interval)
        XCTAssertTrue(over.isEmpty, "war gestern zu Ende")
        let night = entry(ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 21, 22), isAllDay: false), minutes: 240, in: interval)
        XCTAssertEqual(AgendaPlanner.days(night, in: interval, calendar: cal).map { $0.slots[0].time }, [.until(T.date(2026, 12, 22, 2))])
        XCTAssertTrue(entry(.unscheduled(createdAt: now), in: interval).isEmpty)
        XCTAssertTrue(entry(ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 23), isCompleted: true), in: interval).isEmpty)
    }
}
