import XCTest
@testable import RestzeitCore

/// Arbeitstage, schnelles Verschieben, Countdown auf dem Sperrbildschirm, Fokus und „Zuletzt gelöscht“.
final class ExtrasTests: XCTestCase {
    typealias T = TestSupport
    let cal = TestSupport.calendar
    /// Ein Mittwoch.
    let now = TestSupport.date(2026, 12, 23, 10)

    override func tearDown() {
        L10n.language = .de
        super.tearDown()
    }

    // MARK: Feiertage

    private func dates(_ region: HolidayRegion, _ year: Int) -> [String] {
        region.holidays(in: year).sorted().map { T.ymd(T.date(1970, 1, 1).addingTimeInterval(TimeInterval($0) * 86_400)) }
    }

    func testDayNumbers() {
        XCTAssertEqual(DayNumber.of(year: 1970, month: 1, day: 1), 0)
        XCTAssertEqual(DayNumber.of(year: 2000, month: 2, day: 29), 11_016)
        XCTAssertEqual(DayNumber.of(year: 1969, month: 12, day: 31), -1)
        XCTAssertEqual(DayNumber.weekday(of: 0), 3, "Donnerstag")
        XCTAssertEqual(DayNumber.weekday(of: DayNumber.of(year: 2026, month: 12, day: 23)), 2, "Mittwoch")
        XCTAssertEqual(DayNumber.weekday(of: -5), 5, "auch vor 1970")
        // Stimmt über 60 Jahre mit dem Kalender überein.
        for year in stride(from: 1990, through: 2050, by: 3) {
            for month in 1...12 {
                let date = T.date(year, month, 17)
                let days = cal.dayDistance(from: T.date(1970, 1, 1), to: date)
                XCTAssertEqual(DayNumber.of(year: year, month: month, day: 17), days)
                XCTAssertEqual(DayNumber.weekday(of: days), (cal.component(.weekday, from: date) + 5) % 7)
            }
        }
    }

    func testEaster() {
        let known = [(2024, 3, 31), (2025, 4, 20), (2026, 4, 5), (2027, 3, 28), (2028, 4, 16), (2038, 4, 25), (2035, 3, 25)]
        for (year, month, day) in known {
            XCTAssertEqual(DayNumber.easter(in: year), DayNumber.of(year: year, month: month, day: day), "\(year)")
        }
    }

    func testHolidays() {
        XCTAssertEqual(dates(.weekendsOnly, 2027), [])
        XCTAssertEqual(dates(.berlin, 2027), [
            "2027-01-01", "2027-03-08", "2027-03-26", "2027-03-29", "2027-05-01", "2027-05-06", "2027-05-17",
            "2027-10-03", "2027-12-25", "2027-12-26"
        ])
        XCTAssertTrue(dates(.saxony, 2027).contains("2027-11-17"), "Buß- und Bettag")
        XCTAssertTrue(dates(.saxony, 2026).contains("2026-11-18"))
        XCTAssertTrue(dates(.thuringia, 2027).contains("2027-09-20"))
        XCTAssertTrue(dates(.bavaria, 2027).contains("2027-05-27"), "Fronleichnam")
        XCTAssertFalse(dates(.berlin, 2027).contains("2027-10-31"))
        XCTAssertEqual(dates(.austria, 2027).count, 13)
        let counts: [HolidayRegion: Int] = [
            .germany: 9, .badenWuerttemberg: 12, .bavaria: 12, .berlin: 10, .brandenburg: 10, .bremen: 10, .hamburg: 10,
            .hesse: 10, .mecklenburg: 11, .lowerSaxony: 10, .northRhine: 11, .rhineland: 11, .saarland: 12, .saxony: 11,
            .saxonyAnhalt: 11, .schleswig: 10, .thuringia: 11
        ]
        for (region, count) in counts { XCTAssertEqual(dates(region, 2027).count, count, region.rawValue) }
        XCTAssertEqual(Set(HolidayRegion.states).count, 16)
        XCTAssertEqual(HolidayRegion.suggested(forRegion: "DE"), .germany)
        XCTAssertEqual(HolidayRegion.suggested(forRegion: "at"), .austria)
        XCTAssertEqual(HolidayRegion.suggested(forRegion: "US"), .weekendsOnly)
        XCTAssertEqual(HolidayRegion.suggested(forRegion: nil), .weekendsOnly)
    }

    // MARK: Arbeitstage

    private func workdays(_ from: Date, _ to: Date, _ region: HolidayRegion = .weekendsOnly) -> Int {
        Workdays.count(after: from, through: to, region: region, calendar: cal)
    }

    func testWorkdays() {
        XCTAssertEqual(workdays(now, now), 0)
        XCTAssertEqual(workdays(now, T.date(2026, 12, 24)), 1)
        XCTAssertEqual(workdays(now, T.date(2026, 12, 27)), 2, "Donnerstag und Freitag")
        XCTAssertEqual(workdays(now, T.date(2026, 12, 28)), 3)
        XCTAssertEqual(workdays(now, T.date(2027, 1, 4)), 8, "12 Tage sind 8 Arbeitstage")
        XCTAssertEqual(workdays(now, T.date(2027, 1, 4), .berlin), 6, "ohne 25. Dezember und 1. Januar")
        XCTAssertEqual(workdays(now, T.date(2026, 12, 22)), 0, "Vergangenes zählt nicht")
        XCTAssertEqual(workdays(T.date(2026, 12, 24), T.date(2026, 12, 27), .germany), 0, "nur Feiertag und Wochenende")
        XCTAssertEqual(workdays(T.date(2026, 12, 31), T.date(2027, 12, 31)), 261)
        XCTAssertEqual(workdays(T.date(2026, 12, 31), T.date(2027, 12, 31), .berlin), 255, "sechs Feiertage fallen auf Werktage")
        // Uhrzeiten spielen keine Rolle, nur der Tag.
        XCTAssertEqual(workdays(T.date(2026, 12, 23, 23, 59), T.date(2026, 12, 24, 0, 1)), 1)
    }

    func testWorkdaysMatchCountingDayByDay() {
        for region in [HolidayRegion.weekendsOnly, .berlin, .saxony, .austria] {
            for startDay in 0..<9 {
                let start = cal.date(byAdding: .day, value: startDay, to: T.date(2026, 9, 30))!
                var expected = 0
                for offset in 1...460 {
                    let day = cal.date(byAdding: .day, value: offset, to: start)!
                    let number = DayNumber.of(year: T.components(day).year!, month: T.components(day).month!, day: T.components(day).day!)
                    if !DayNumber.isWeekend(number) && !region.holidays(in: T.components(day).year!).contains(number) { expected += 1 }
                    XCTAssertEqual(workdays(start, day, region), expected, "\(region) \(T.ymd(start)) \(T.ymd(day))")
                }
            }
        }
    }

    func testWorkdayTexts() {
        let due = ItemSchedule(kind: .task, dueDate: T.date(2027, 1, 4), createdAt: T.date(2026, 12, 1))
        XCTAssertEqual(Countdown.phrase(for: due, now: now, calendar: cal), "In 12 Tagen")
        XCTAssertEqual(Countdown.phrase(for: due, now: now, calendar: cal, workdays: .weekendsOnly), "Noch 8 Arbeitstage")
        XCTAssertEqual(Countdown.badge(for: due, now: now, calendar: cal, workdays: .berlin), CountdownBadgeText(value: "6", unit: "Arbeitstage"))
        let monday = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 28))
        XCTAssertEqual(Countdown.phrase(for: monday, now: T.date(2026, 12, 25), calendar: cal, workdays: .germany), "Noch 1 Arbeitstag")
        XCTAssertEqual(Countdown.badge(for: monday, now: T.date(2026, 12, 25), calendar: cal, workdays: .germany).unit, "Arbeitstag")
        let sunday = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 27))
        XCTAssertEqual(Countdown.phrase(for: sunday, now: T.date(2026, 12, 24), calendar: cal, workdays: .germany), "Kein Arbeitstag mehr")
        // Heute, morgen und Überfälliges bleiben, wie sie sind.
        let tomorrow = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 24))
        XCTAssertEqual(Countdown.phrase(for: tomorrow, now: now, calendar: cal, workdays: .berlin), "Morgen")
        XCTAssertEqual(Countdown.badge(for: tomorrow, now: now, calendar: cal, workdays: .berlin), CountdownBadgeText(value: "1", unit: "Tag"))
        let late = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 18))
        XCTAssertEqual(Countdown.phrase(for: late, now: now, calendar: cal, workdays: .berlin), "Seit 5 Tagen überfällig")
        L10n.language = .en
        XCTAssertEqual(Countdown.phrase(for: due, now: now, calendar: cal, workdays: .weekendsOnly), "8 workdays left")
    }

    func testWorkdayScale() {
        let schedule = ItemSchedule(kind: .task, dueDate: T.date(2027, 1, 4), createdAt: T.date(2026, 12, 14))
        let scale = RunningTimePlanner.scale(for: schedule, now: now, calendar: cal, limit: 60, workdays: .weekendsOnly)
        XCTAssertEqual(scale, TimeScale(unit: .workday, count: 15, remaining: 8), "8 vor uns, 7 seit dem Anlegen")
        XCTAssertTrue(scale.isMajor(5))
        XCTAssertFalse(scale.isMajor(7))
        XCTAssertEqual(RunningTimePlanner.scale(for: schedule, now: now, calendar: cal, limit: 60).unit, .day)
        // Weit weg: Wochen, wie sonst auch.
        let far = ItemSchedule(kind: .task, dueDate: T.date(2027, 9, 1), createdAt: now)
        XCTAssertEqual(RunningTimePlanner.scale(for: far, now: now, calendar: cal, limit: 60, workdays: .berlin).unit, .week)
        // Morgen: Stunden, wie sonst auch.
        let soon = ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 24, 8), isAllDay: false, createdAt: now)
        XCTAssertEqual(RunningTimePlanner.scale(for: soon, now: now, calendar: cal, limit: 60, workdays: .berlin).unit, .hour)
    }

    func testWidgetItemKeepsWorkdays() throws {
        let item = WidgetItem(
            id: UUID(), title: "Abgabe", symbolName: "calendar", colorHex: "#2A7AB8", categoryID: nil, isPinned: false,
            schedule: ItemSchedule(kind: .task, dueDate: now), workdays: .berlin
        )
        let snapshot = WidgetSnapshot(generatedAt: now, countdownStyle: .days, items: [item], categories: [])
        XCTAssertEqual(try WidgetSnapshot.decode(snapshot.encoded()).items.first?.workdays, .berlin)
        // Schnappschüsse von vorher kennen das Feld nicht, unbekannte Kennungen stören nicht.
        var older = item
        older.workdaysRaw = nil
        XCTAssertNil(older.workdays)
        older.workdaysRaw = "xx"
        XCTAssertNil(older.workdays)
        // „Keine Feiertage“ ist etwas anderes als „keine Arbeitstage“.
        older.workdaysRaw = HolidayRegion.weekendsOnly.rawValue
        XCTAssertEqual(older.workdays, .weekendsOnly)
    }

    // MARK: Verschieben

    private func choices(_ schedule: ItemSchedule, _ now: Date, skipsWeekend: Bool = false) -> [String] {
        PostponePlanner.choices(for: schedule, now: now, calendar: cal, skipsWeekend: skipsWeekend).map {
            "\($0.target.rawValue) \(T.ymd($0.date))"
        }
    }

    func testPostponeChoices() {
        let late = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 20))
        XCTAssertEqual(choices(late, now), ["today 2026-12-23", "tomorrow 2026-12-24", "weekend 2026-12-26", "nextWeek 2026-12-28"])
        XCTAssertEqual(choices(late, now, skipsWeekend: true), ["today 2026-12-23", "tomorrow 2026-12-24", "nextWeek 2026-12-28"])
        // Der jetzige Termin ist kein Vorschlag.
        let today = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 23))
        XCTAssertEqual(choices(today, now), ["tomorrow 2026-12-24", "weekend 2026-12-26", "nextWeek 2026-12-28"])
        let monday = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 28))
        XCTAssertEqual(choices(monday, now), ["today 2026-12-23", "tomorrow 2026-12-24", "weekend 2026-12-26"])
        // Freitag: Morgen ist schon Wochenende. Samstag und Sonntag: kein „Wochenende“.
        XCTAssertEqual(choices(late, T.date(2026, 12, 25)), ["today 2026-12-25", "tomorrow 2026-12-26", "nextWeek 2026-12-28"])
        XCTAssertEqual(choices(late, T.date(2026, 12, 26)), ["today 2026-12-26", "tomorrow 2026-12-27", "nextWeek 2026-12-28"])
        XCTAssertEqual(choices(late, T.date(2026, 12, 27)), ["today 2026-12-27", "tomorrow 2026-12-28"])
        XCTAssertEqual(choices(late, T.date(2026, 12, 28)), ["today 2026-12-28", "tomorrow 2026-12-29", "weekend 2027-01-02", "nextWeek 2027-01-04"])
        // Ohne Termin kommt alles in Frage.
        XCTAssertEqual(choices(.unscheduled(createdAt: now), now).count, 4)
    }

    func testPostponeKeepsTheTime() {
        let late = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 21, 16, 30), isAllDay: false)
        func date(_ days: Int, _ now: Date) -> Date { PostponePlanner.date(in: days, for: late, now: now, calendar: cal) }
        XCTAssertEqual(date(0, now), T.date(2026, 12, 23, 16, 30), "heute noch möglich")
        XCTAssertEqual(date(1, now), T.date(2026, 12, 24, 16, 30))
        XCTAssertEqual(date(0, T.date(2026, 12, 23, 17, 10)), T.date(2026, 12, 23, 18), "vorbei: nächste volle Stunde")
        XCTAssertEqual(date(0, T.date(2026, 12, 23, 23, 20)), T.date(2026, 12, 23, 23, 59), "nicht erst morgen")
        // Heute früh fällig und schon vorbei
        let morning = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 23, 8), isAllDay: false)
        XCTAssertEqual(PostponePlanner.choices(for: morning, now: now, calendar: cal).first?.date, T.date(2026, 12, 23, 11))
        // Ganztägig und ohne Termin: 12 Uhr, wie überall
        XCTAssertEqual(PostponePlanner.date(in: 1, for: .unscheduled(createdAt: now), now: now, calendar: cal), T.date(2026, 12, 24))
        let moved = late.postponed(to: date(0, T.date(2026, 12, 23, 17, 10)), calendar: cal)
        XCTAssertEqual(moved.state(now: T.date(2026, 12, 23, 17, 10), calendar: cal), .today, "nicht gleich wieder überfällig")
    }

    // MARK: Countdown auf dem Sperrbildschirm

    func testLiveCountdownSlots() {
        let a = UUID(), b = UUID(), c = UUID()
        func slots(_ entries: [(UUID, Date)], canSchedule: Bool = true, limit: Int = 4) -> [LiveCountdownSlot] {
            LiveCountdownPlanner.slots(entries.map { (itemID: $0.0, due: $0.1) }, now: now, canSchedule: canSchedule, limit: limit)
        }
        // Zwei Stunden vorher, bei nahen Terminen sofort
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 15))]), [LiveCountdownSlot(itemID: a, start: T.date(2026, 12, 23, 13), due: T.date(2026, 12, 23, 15))])
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 11))]).first?.start, now)
        // Nie zwei zugleich: Der zweite wartet, bis der erste vorbei ist.
        let pair = slots([(b, T.date(2026, 12, 23, 12)), (a, T.date(2026, 12, 23, 11))])
        XCTAssertEqual(pair.map(\.itemID), [a, b])
        XCTAssertEqual(pair.map(\.start), [now, T.date(2026, 12, 23, 11)])
        // Fast gleichzeitig: Der zweite entfällt.
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 11)), (b, T.date(2026, 12, 23, 11, 3))]).map(\.itemID), [a])
        // Kurz vor dem Termin geöffnet: noch zu sehen. Vorbei: nicht mehr.
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 10, 4))]).count, 1)
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 10)), (b, T.date(2026, 12, 23, 9))]), [])
        XCTAssertEqual(slots([(a, T.date(2026, 12, 24)), (b, T.date(2026, 12, 25)), (c, T.date(2026, 12, 26))], limit: 2).map(\.itemID), [a, b])
        // Ohne Planung durch iOS: nur, was in den nächsten vier Stunden kommt, und nur einer.
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 13, 30)), (b, T.date(2026, 12, 23, 13, 50))], canSchedule: false).map(\.itemID), [a])
        XCTAssertEqual(slots([(a, T.date(2026, 12, 23, 14, 30))], canSchedule: false), [])
    }

    func testLiveCountdownKey() {
        let slot = LiveCountdownSlot(itemID: UUID(), start: now, due: T.date(2026, 12, 23, 15))
        XCTAssertEqual(LiveCountdownSlot.due(ofKey: slot.key), slot.due)
        XCTAssertNotEqual(slot.key, LiveCountdownSlot.key(itemID: slot.itemID, due: T.date(2026, 12, 23, 16)))
        XCTAssertNil(LiveCountdownSlot.due(ofKey: "kaputt"))
    }

    // MARK: Fokus

    func testFocusSpace() {
        let normal = FocusSpace(space: .personal)
        XCTAssertEqual(normal.applying(nil), normal)
        let working = normal.applying(.work)
        XCTAssertEqual(working, FocusSpace(space: .work, forced: .work, before: .personal))
        XCTAssertEqual(working.applying(nil), normal, "danach wieder wie vorher")
        // Von Hand zurückgeschaltet, solange der Fokus läuft: Das bleibt so, auch wenn die App ihn noch einmal liest.
        var changed = working
        changed.space = .personal
        XCTAssertEqual(changed.applying(.work), changed)
        XCTAssertEqual(changed.applying(nil), normal)
        // Direkt von einem Fokus in den nächsten
        XCTAssertEqual(working.applying(.personal).applying(nil), normal)
        // Ein Fokus, der ohnehin zum gewählten Bereich passt
        XCTAssertEqual(FocusSpace(space: .work).applying(.work).applying(nil), FocusSpace(space: .work))
    }

    // MARK: Fingerabdruck

    func testFingerprintIsStable() {
        XCTAssertEqual(Fingerprint.of(""), "cbf29ce484222325-0")
        XCTAssertEqual(Fingerprint.of("a"), "af63dc4c8601ec8c-1", "bekannter Wert für FNV-1a")
        XCTAssertNotEqual(Fingerprint.of("Zahnarzt"), Fingerprint.of("Zahnartz"))
    }

    // MARK: Zuletzt gelöscht

    func testTrashPolicy() {
        func text(_ day: Date) -> String { TrashPolicy.text(deletedAt: now, now: day, calendar: cal) }
        XCTAssertEqual(text(now), "Noch 30 Tage")
        XCTAssertEqual(text(T.date(2027, 1, 21)), "Noch 1 Tag")
        XCTAssertEqual(text(T.date(2027, 1, 22)), "Nur noch heute")
        XCTAssertFalse(TrashPolicy.isExpired(deletedAt: now, now: T.date(2027, 1, 22, 23), calendar: cal))
        XCTAssertTrue(TrashPolicy.isExpired(deletedAt: now, now: T.date(2027, 1, 23, 0), calendar: cal))
        // Uhr verstellt: nicht länger als 30 Tage
        XCTAssertEqual(TrashPolicy.daysLeft(deletedAt: now, now: T.date(2026, 12, 1), calendar: cal), 30)
    }

    func testRecordSurvivesTheTrash() throws {
        let record = ItemRecord(
            id: UUID(), title: "Zahnarzt", notes: "Karte mitnehmen",
            schedule: ItemSchedule(kind: .event, dueDate: T.date(2027, 1, 5, 10), isAllDay: false, createdAt: now), isPinned: true,
            symbolName: "cross.case.fill", colorHex: nil, reminderOffsets: [0, 60], categoryID: UUID(), updatedAt: now,
            sourceIdentifier: "ek:123", sourceName: "Privat",
            completions: [CompletionEntry(id: UUID(), completedAt: now, dueDate: now, wasSkipped: false, note: nil)],
            details: EntryDetails(location: "Kantstraße", checklist: "[ ] Röntgenbild")
        )
        XCTAssertEqual(try ItemRecord.decode(record.encoded()), record)
        XCTAssertThrowsError(try ItemRecord.decode(Data("{}".utf8)))
    }
}
