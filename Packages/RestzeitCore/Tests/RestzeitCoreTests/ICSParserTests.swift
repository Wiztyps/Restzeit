import XCTest
@testable import RestzeitCore

final class ICSParserTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    let sample = """
    BEGIN:VCALENDAR
    VERSION:2.0
    PRODID:-//Google Inc//Google Calendar 70.9054//EN
    BEGIN:VEVENT
    DTSTART;VALUE=DATE:19650512
    DTEND;VALUE=DATE:19650513
    RRULE:FREQ=YEARLY
    SUMMARY:Geburtstag Mama
    UID:birthday-1@google.com
    DESCRIPTION:Blumen besorgen\\, Kuchen backen\\nNicht vergessen!
    END:VEVENT
    BEGIN:VEVENT
    DTSTART;TZID=Europe/Berlin:20261215T183000
    DTEND;TZID=Europe/Berlin:20261215T200000
    SUMMARY:Konzert in der Philhar
     monie
    LOCATION:Berlin\\, Philharmonie
    UID:concert-2@example.com
    BEGIN:VALARM
    ACTION:DISPLAY
    DESCRIPTION:Alarmtext darf nicht übernommen werden
    TRIGGER:-PT30M
    END:VALARM
    END:VEVENT
    BEGIN:VEVENT
    DTSTART:20261220T090000Z
    SUMMARY:Call mit Team
    UID:utc-3@example.com
    RRULE:FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE
    END:VEVENT
    BEGIN:VEVENT
    DTSTART:20261222T100000Z
    SUMMARY:Abgesagt
    STATUS:CANCELLED
    UID:cancel-4
    END:VEVENT
    BEGIN:VEVENT
    DTSTART:20261223T100000Z
    RECURRENCE-ID:20261223T100000Z
    SUMMARY:Ausnahme
    UID:utc-3@example.com
    END:VEVENT
    BEGIN:VTODO
    DUE;VALUE=DATE:20270115
    SUMMARY:Steuererklärung abgeben
    UID:todo-5
    END:VTODO
    BEGIN:VTODO
    DUE;VALUE=DATE:20270115
    SUMMARY:Erledigte Aufgabe
    STATUS:COMPLETED
    UID:todo-6
    END:VTODO
    BEGIN:VEVENT
    DTSTART;TZID="W. Europe Standard Time":20270301T080000
    SUMMARY:Outlook-Termin
    END:VEVENT
    BEGIN:VEVENT
    DTSTART;VALUE=DATE:20200101
    RRULE:FREQ=MONTHLY;UNTIL=20210101
    SUMMARY:Beendete Serie
    UID:ended-7
    END:VEVENT
    END:VCALENDAR
    """

    func testParsesGoogleStyleCalendar() throws {
        let events = ICSParser.parse(sample.replacingOccurrences(of: "\n", with: "\r\n"), calendar: cal, now: now)
        XCTAssertEqual(events.map(\.summary), [
            "Geburtstag Mama", "Konzert in der Philharmonie", "Call mit Team",
            "Steuererklärung abgeben", "Outlook-Termin", "Beendete Serie"
        ])

        let birthday = events[0]
        XCTAssertTrue(birthday.isAllDay)
        XCTAssertEqual(T.ymd(birthday.start), "1965-05-12")
        XCTAssertEqual(T.components(birthday.start).hour, 12)
        XCTAssertEqual(birthday.rule, RepeatRule(mode: .fixed, interval: 1, unit: .year))
        XCTAssertFalse(birthday.hasComplexRecurrence)
        XCTAssertEqual(birthday.notes, "Blumen besorgen, Kuchen backen\nNicht vergessen!")
        XCTAssertEqual(birthday.uid, "birthday-1@google.com")

        let concert = events[1]
        XCTAssertFalse(concert.isAllDay)
        XCTAssertEqual(T.components(concert.start).hour, 18)
        XCTAssertEqual(T.components(concert.start).minute, 30)
        XCTAssertEqual(concert.location, "Berlin, Philharmonie")
        XCTAssertNil(concert.notes, "Text aus VALARM darf nicht übernommen werden")

        let call = events[2]
        XCTAssertEqual(T.components(call.start).hour, 10, "09:00 UTC = 10:00 Uhr in Berlin")
        XCTAssertEqual(call.rule, RepeatRule(mode: .fixed, interval: 2, unit: .week))
        XCTAssertTrue(call.hasComplexRecurrence)

        let todo = events[3]
        XCTAssertTrue(todo.isTodo)
        XCTAssertEqual(T.ymd(todo.start), "2027-01-15")

        let outlook = events[4]
        XCTAssertEqual(T.components(outlook.start).hour, 8)
        XCTAssertNil(outlook.uid)

        XCTAssertNil(events[5].rule, "beendete Serien gelten als einmalig")
    }

    func testCandidateUsesNextOccurrence() {
        let events = ICSParser.parse(sample, calendar: cal, now: now)
        let candidate = events[0].candidate(sourceName: "Google", now: now, calendar: cal)
        XCTAssertEqual(candidate.id, "ics:birthday-1@google.com")
        XCTAssertEqual(T.ymd(candidate.nextDate), "2027-05-12")
        XCTAssertEqual(T.ymd(candidate.anchorDate), "1965-05-12")
        XCTAssertEqual(candidate.suggestedKind, .event)

        let schedule = candidate.schedule(as: .event, now: now, calendar: cal)
        XCTAssertEqual(schedule.yearCount(now: now, calendar: cal), 62)

        let todo = events[3].candidate(sourceName: "Datei", now: now, calendar: cal)
        XCTAssertEqual(todo.suggestedKind, .task)

        let outlook = events[4].candidate(sourceName: "Datei", now: now, calendar: cal)
        XCTAssertTrue(outlook.id.hasPrefix("ics:Outlook-Termin@"))
    }

    func testLineParsingWithQuotedColon() {
        let line = ICSParser.parseLine("ATTENDEE;CN=\"Doe: John\";ROLE=REQ-PARTICIPANT:mailto:john@example.com")
        XCTAssertEqual(line?.name, "ATTENDEE")
        XCTAssertEqual(line?.params["CN"], "Doe: John")
        XCTAssertEqual(line?.params["ROLE"], "REQ-PARTICIPANT")
        XCTAssertEqual(line?.value, "mailto:john@example.com")
        XCTAssertNil(ICSParser.parseLine("kein Doppelpunkt"))
    }

    func testUnescape() {
        XCTAssertEqual(ICSParser.unescape("a\\nb\\, c\\; d\\\\e"), "a\nb, c; d\\e")
    }

    func testSimpleWeeklyByDayIsNotComplex() {
        let parsed = ICSParser.parseRule("FREQ=WEEKLY;BYDAY=TU", calendar: cal, now: now)
        XCTAssertEqual(parsed.rule, RepeatRule(mode: .fixed, interval: 1, unit: .week))
        XCTAssertFalse(parsed.complex)

        let monthlyLastFriday = ICSParser.parseRule("FREQ=MONTHLY;BYDAY=-1FR", calendar: cal, now: now)
        XCTAssertTrue(monthlyLastFriday.complex)

        let hourly = ICSParser.parseRule("FREQ=HOURLY", calendar: cal, now: now)
        XCTAssertNil(hourly.rule)
    }

    func testIgnoresGarbage() {
        XCTAssertTrue(ICSParser.parse("Das ist keine Kalenderdatei", calendar: cal, now: now).isEmpty)
        XCTAssertTrue(ICSParser.parse("BEGIN:VEVENT\nSUMMARY:Ohne Datum\nEND:VEVENT", calendar: cal, now: now).isEmpty)
    }
}
