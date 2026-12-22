import XCTest
@testable import RestzeitCore

/// Inhalte, die über „Teilen“ ankommen: Veranstaltungen von Webseiten, Kalenderdateien mit Dauer.
final class SharedContentTests: XCTestCase {
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 22, 10)

    private func entries(_ json: String) -> [ParsedEntry] {
        WebEvent.entries(jsonLD: [json], link: "https://example.org/seite", now: now, calendar: T.calendar)
    }

    func testConcertPage() throws {
        let entry = try XCTUnwrap(entries("""
        {"@context":"https://schema.org","@type":"MusicEvent","name":"Silvesterkonzert &amp; Empfang","startDate":"2026-12-31T19:30:00+01:00",
         "endDate":"2026-12-31T22:00:00+01:00","description":"<p>Beethoven, <b>9. Sinfonie</b></p>","url":"https://example.org/konzert",
         "location":{"@type":"Place","name":"Philharmonie","address":{"@type":"PostalAddress","streetAddress":"Herbert-von-Karajan-Str. 1","postalCode":"10785","addressLocality":"Berlin"}}}
        """).first)
        XCTAssertEqual(entry.title, "Silvesterkonzert & Empfang")
        XCTAssertEqual(entry.date, T.date(2026, 12, 31, 19, 30))
        XCTAssertFalse(entry.isAllDay)
        XCTAssertEqual(entry.durationMinutes, 150)
        XCTAssertEqual(entry.location, "Philharmonie, Herbert-von-Karajan-Str. 1, 10785 Berlin")
        XCTAssertEqual(entry.link, "https://example.org/konzert")
        XCTAssertEqual(entry.notes, "Beethoven, 9. Sinfonie")
        XCTAssertEqual(entry.kind, .event)
    }

    func testGraphListsAndPlainPlaces() {
        let found = entries("""
        {"@graph":[{"@type":"WebPage","name":"Programm"},
          {"@type":["Event","TheaterEvent"],"name":"Theater","startDate":"2027-01-10T20:00","location":"Stadthalle"},
          {"@type":"Event","name":"Flohmarkt","startDate":"2027-01-03"},
          {"@type":"Event","name":"Flohmarkt","startDate":"2027-01-03"},
          {"@type":"Event","name":"Gestern","startDate":"2026-12-21"}]}
        """)
        XCTAssertEqual(found.map(\.title), ["Flohmarkt", "Theater"])
        XCTAssertEqual(found[0].date, T.date(2027, 1, 3, 12))
        XCTAssertTrue(found[0].isAllDay)
        XCTAssertEqual(found[0].link, "https://example.org/seite")
        XCTAssertEqual(found[1].date, T.date(2027, 1, 10, 20))
        XCTAssertEqual(found[1].location, "Stadthalle")
    }

    func testFestivalOverSeveralDaysAndMidnight() throws {
        let entry = try XCTUnwrap(entries(#"[{"@type":"Festival","name":"Fest","startDate":"2027-06-17","endDate":"2027-06-20"}]"#).first)
        XCTAssertEqual(entry.durationMinutes, 4 * 1440)
        let midnight = try XCTUnwrap(entries(#"{"@type":"Event","name":"Messe","startDate":"2027-02-01T00:00:00+01:00"}"#).first)
        XCTAssertTrue(midnight.isAllDay)
        XCTAssertEqual(midnight.date, T.date(2027, 2, 1, 12))
    }

    func testPlainTextFromHTML() {
        let html = "<html><head><title>x</title></head><body><h1>Einladung</h1><p>Am 5. Januar&nbsp;um 10 Uhr<br>Ort: B&uuml;ro</p><script>var a = '<b>';</script></body></html>"
        XCTAssertEqual(WebEvent.plainText(html), "Einladung\nAm 5. Januar um 10 Uhr\nOrt: Büro")
    }

    func testUnusableDataIsIgnored() {
        XCTAssertTrue(entries("{kaputt").isEmpty)
        XCTAssertTrue(entries(#"{"@type":"Event","name":"Ohne Datum"}"#).isEmpty)
        XCTAssertTrue(entries(#"{"@type":"Product","name":"Schuhe","startDate":"2027-01-01"}"#).isEmpty)
    }

    func testCalendarFileKeepsDuration() throws {
        let text = """
        BEGIN:VCALENDAR
        BEGIN:VEVENT
        UID:1
        SUMMARY:Flug nach Lissabon
        LOCATION:BER Terminal 1
        DTSTART;TZID=Europe/Berlin:20270103T182000
        DTEND;TZID=Europe/Berlin:20270103T214500
        END:VEVENT
        BEGIN:VEVENT
        UID:2
        SUMMARY:Messe
        DTSTART;VALUE=DATE:20270201
        DTEND;VALUE=DATE:20270204
        END:VEVENT
        BEGIN:VEVENT
        UID:3
        SUMMARY:Feiertag
        DTSTART;VALUE=DATE:20270401
        DTEND;VALUE=DATE:20270402
        END:VEVENT
        BEGIN:VEVENT
        UID:4
        SUMMARY:Kurs
        DTSTART:20270105T170000Z
        DURATION:PT1H30M
        END:VEVENT
        END:VCALENDAR
        """
        let events = ICSParser.parse(text, calendar: T.calendar, now: now)
        XCTAssertEqual(events.map(\.durationMinutes), [205, 3 * 1440, 0, 90])
        let entry = events[0].candidate(sourceName: "Test", now: now, calendar: T.calendar).parsedEntry
        XCTAssertEqual(entry.title, "Flug nach Lissabon")
        XCTAssertEqual(entry.location, "BER Terminal 1")
        XCTAssertEqual(entry.date, T.date(2027, 1, 3, 18, 20))
        XCTAssertEqual(entry.durationMinutes, 205)
        XCTAssertEqual(entry.kind, .event)
    }
}
