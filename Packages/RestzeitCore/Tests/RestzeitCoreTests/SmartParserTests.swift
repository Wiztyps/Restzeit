import XCTest
@testable import RestzeitCore

/// „Heute“ in allen Tests: Dienstag, 22. Dezember 2026, 10:00 Uhr.
final class SmartParserTests: XCTestCase {
    typealias T = TestSupport
    let cal = TestSupport.calendar
    let now = TestSupport.date(2026, 12, 22, 10)
    let lists = ["Haushalt", "Persönlich", "Finanzen"]

    private func quick(_ text: String) -> ParsedEntry {
        SmartParser.quick(text, now: now, calendar: cal, lists: lists)
    }

    private func stamp(_ entry: ParsedEntry) -> String {
        guard let date = entry.date else { return "–" }
        let c = T.components(date)
        return entry.isAllDay ? T.ymd(date) : T.ymd(date) + String(format: " %02d:%02d", c.hour!, c.minute!)
    }

    private func check(_ text: String, _ title: String, _ date: String, file: StaticString = #filePath, line: UInt = #line) {
        let entry = quick(text)
        XCTAssertEqual(entry.title, title, "Titel: \(text)", file: file, line: line)
        XCTAssertEqual(stamp(entry), date, "Termin: \(text)", file: file, line: line)
    }

    func testWithoutDate() {
        check("Milch kaufen", "Milch kaufen", "–")
        check("Buch zurückgeben", "Buch zurückgeben", "–")
        check("Version 1.1 testen", "Version 1.1 testen", "–")
        check("3 Eier und 500 g Mehl", "3 Eier und 500 g Mehl", "–")
    }

    func testRelativeDays() {
        check("Morgen Milch kaufen", "Milch kaufen", "2026-12-23")
        check("Milch kaufen heute", "Milch kaufen", "2026-12-22")
        check("übermorgen Paket abholen", "Paket abholen", "2026-12-24")
        check("Filter wechseln in 3 Tagen", "Filter wechseln", "2026-12-25")
        check("in zwei Wochen Reifen wechseln", "Reifen wechseln", "2027-01-05")
        check("Zahnarzt am Freitag", "Zahnarzt", "2026-12-25")
        check("nächsten Dienstag Müll rausbringen", "Müll rausbringen", "2026-12-29")
        check("nächste Woche Mittwoch Baubesprechung", "Baubesprechung", "2026-12-30")
        check("bis Montag Steuer abgeben", "Steuer abgeben", "2026-12-28")
    }

    func testDates() {
        check("Miete überweisen am 1.1.", "Miete überweisen", "2027-01-01")
        check("Konzert 31.12. um 20 Uhr", "Konzert", "2026-12-31 20:00")
        check("Abgabe bis 24.12", "Abgabe", "2026-12-24")
        check("Prüfung am Fr., 15. Januar 2027", "Prüfung", "2027-01-15")
        check("5. Februar Geburtstag Anna", "Geburtstag Anna", "2027-02-05")
        check("Pass verlängern 2027-03-01", "Pass verlängern", "2027-03-01")
        check("Rechnung 03.02.27", "Rechnung", "2027-02-03")
    }

    func testTimes() {
        check("15:30 Uhr Friseur", "Friseur", "2026-12-22 15:30")
        check("Friseur um 9", "Friseur", "2026-12-23 09:00")
        check("morgen um 15.45 Uhr Kita", "Kita", "2026-12-23 15:45")
        check("morgen früh Brötchen holen", "Brötchen holen", "2026-12-23 08:00")
        check("heute Abend Mama anrufen", "Mama anrufen", "2026-12-22 19:00")
        check("Treffen um halb 8", "Treffen", "2026-12-23 07:30")
        check("Nudeln in 20 Minuten abgießen", "Nudeln abgießen", "2026-12-22 10:20")
        let meeting = quick("Besprechung morgen 14:00-15:30")
        XCTAssertEqual(meeting.title, "Besprechung")
        XCTAssertEqual(stamp(meeting), "2026-12-23 14:00")
        XCTAssertEqual(meeting.durationMinutes, 90)
        XCTAssertEqual(meeting.kind, .event)
        XCTAssertEqual(quick("Kurs von 18 bis 20 Uhr").durationMinutes, 120)
    }

    func testRepeats() {
        let trash = quick("jeden Montag Müll rausbringen")
        XCTAssertEqual(trash.title, "Müll rausbringen")
        XCTAssertEqual(trash.rule, RepeatRule(mode: .fixed, interval: 1, unit: .week))
        XCTAssertEqual(stamp(trash), "2026-12-28")
        XCTAssertEqual(quick("Miete monatlich am 1.1. überweisen").rule, RepeatRule(mode: .fixed, interval: 1, unit: .month))
        XCTAssertEqual(quick("Miete monatlich am 1.1. überweisen").title, "Miete überweisen")
        let filter = quick("Wasserfilter alle 6 Wochen nach Erledigung wechseln")
        XCTAssertEqual(filter.rule, RepeatRule(mode: .afterCompletion, interval: 6, unit: .week))
        XCTAssertEqual(filter.title, "Wasserfilter wechseln")
        XCTAssertEqual(filter.kind, .task)
        XCTAssertEqual(stamp(filter), "2026-12-22", "beginnt heute, wenn kein Tag genannt ist")
        XCTAssertEqual(quick("täglich Tabletten nehmen").rule.unit, .day)
        XCTAssertEqual(quick("alle zwei Jahre TÜV").rule, RepeatRule(mode: .fixed, interval: 2, unit: .year))
    }

    func testDetails() {
        let entry = quick("Zahnarzt morgen 8:15 @Praxis am Park #haushalt !!")
        XCTAssertEqual(entry.title, "Zahnarzt")
        XCTAssertEqual(entry.location, "Praxis am Park #haushalt !!".components(separatedBy: " #").first)
        XCTAssertEqual(entry.listName, "Haushalt")
        XCTAssertEqual(entry.priority, .medium)

        let street = quick("Übergabe am 4.1. um 11 Uhr in der Musterstraße 12, 12345 Berlin")
        XCTAssertEqual(street.title, "Übergabe")
        XCTAssertEqual(street.location, "Musterstraße 12, 12345 Berlin")
        XCTAssertEqual(stamp(street), "2027-01-04 11:00")

        let web = quick("Tickets kaufen www.example.com/tickets")
        XCTAssertEqual(web.link, "https://www.example.com/tickets")
        XCTAssertEqual(web.title, "Tickets kaufen")
        XCTAssertEqual(quick("Handwerker anrufen 030 1234567").contact, "030 1234567")
        XCTAssertEqual(quick("Mail an info@example.com schreiben").contact, "info@example.com")
    }

    /// Straßen und Plätze auch ohne Hausnummer, aber nur mit Vorwort davor.
    func testPlacesWithoutNumber() {
        func place(_ text: String, _ title: String, _ location: String, line: UInt = #line) {
            let entry = quick(text)
            XCTAssertEqual(entry.title, title, line: line)
            XCTAssertEqual(entry.location, location, line: line)
        }
        place("Zahnarzt am 5. Januar 10 Uhr in der Kantstraße", "Zahnarzt", "Kantstraße")
        XCTAssertEqual(stamp(quick("Zahnarzt am 5. Januar 10 Uhr in der Kantstraße")), "2027-01-05 10:00")
        place("Treffen morgen 18 Uhr am Potsdamer Platz", "Treffen", "Potsdamer Platz")
        place("Paket auf dem Kurfürstendamm abholen", "Paket abholen", "Kurfürstendamm")
        place("Dinner on Friday at 7 pm in Baker Street", "Dinner", "Baker Street")
        place("Dentist tomorrow at 3pm at 5 Main Street", "Dentist", "5 Main Street")
        // Kein Ort
        place("Brot auf dem Heimweg kaufen", "Brot auf dem Heimweg kaufen", "")
        place("Straße fegen", "Straße fegen", "")
        place("Kantstraße fotografieren", "Kantstraße fotografieren", "")
        place("Road trip planen", "Road trip planen", "")
        XCTAssertEqual(quick("Dinner 12 February 2027 7:30 pm").location, "")
        XCTAssertEqual(quick("Pack for 12 February Road trip").location, "")
    }

    /// Der Satz aus der Einführung muss an jedem Tag vollständig erkannt werden.
    func testIntroSentence() {
        let language = L10n.language
        defer { L10n.language = language }
        for (code, title, location) in [(AppLanguage.de, "Zahnarzt", "Kantstraße"), (.en, "Dentist", "Main Street")] {
            L10n.language = code
            for day in 0..<14 {
                let now = T.calendar.date(byAdding: .day, value: day, to: T.date(2026, 12, 22, 12))!
                let entry = SmartParser.quick(AppText.introSentence, now: now, calendar: T.calendar)
                XCTAssertEqual(entry.title, title)
                XCTAssertEqual(entry.location, location)
                XCTAssertFalse(entry.isAllDay)
                let parts = entry.date.map { T.calendar.dateComponents([.weekday, .hour, .minute], from: $0) }
                XCTAssertEqual(parts?.weekday, 3, "Dienstag")
                XCTAssertEqual(parts?.hour, 10)
                XCTAssertTrue(entry.date.map { $0 > now } ?? false)
            }
        }
    }

    func testDictation() {
        check("Erinnere mich morgen um 15 Uhr daran, den Filter zu wechseln", "Filter wechseln", "2026-12-23 15:00")
        check("Erinnere mich an die Steuererklärung am 31. Juli", "Steuererklärung", "2027-07-31")
        check("Neue Aufgabe: Fenster putzen", "Fenster putzen", "–")
    }

    func testEnglish() {
        check("Dentist tomorrow at 3pm", "Dentist", "2026-12-23 15:00")
        check("Pay rent on January 1st", "Pay rent", "2027-01-01")
        check("remind me to call mom on Friday", "Call mom", "2026-12-25")
        check("Dinner 12 February 2027 7:30 pm", "Dinner", "2027-02-12 19:30")
        XCTAssertEqual(quick("Water plants every 3 days").rule, RepeatRule(mode: .fixed, interval: 3, unit: .day))
        XCTAssertEqual(quick("Change filter every 2 months after completion").rule.mode, .afterCompletion)
    }

    func testDocumentFromMail() {
        let text = """
        Hallo zusammen,

        wir laden euch herzlich ein zum Sommerfest am Samstag, 26. Juni 2027, 15:00 bis 22:00 Uhr.

        Ort: Vereinsheim, Musterweg 3, 12345 Berlin
        Anmeldung unter fest@example.com oder https://example.com/fest.
        """
        let entry = SmartParser.document(text, title: "Fwd: Einladung Sommerfest", now: now, calendar: cal)
        XCTAssertEqual(entry.title, "Einladung Sommerfest")
        XCTAssertEqual(stamp(entry), "2027-06-26 15:00")
        XCTAssertEqual(entry.durationMinutes, 420)
        XCTAssertEqual(entry.location, "Vereinsheim, Musterweg 3, 12345 Berlin")
        XCTAssertEqual(entry.link, "https://example.com/fest")
        XCTAssertEqual(entry.contact, "fest@example.com")
        XCTAssertEqual(entry.kind, .event)
        XCTAssertTrue(entry.notes.contains("Vereinsheim"))
    }

    func testDocumentSkipsGreetingAndPastDates() {
        let text = "Guten Tag,\nIhre Rechnung vom 02.12.2026 ist da.\nBitte bis zum 08.01.2027 bezahlen."
        let entry = SmartParser.document(text, now: now, calendar: cal)
        XCTAssertEqual(entry.title, "Ihre Rechnung vom 02.12.2026 ist da.")
        XCTAssertEqual(stamp(entry), "2027-01-08")
        XCTAssertEqual(entry.kind, .task)
    }

    func testDocumentSingleLineBehavesLikeQuick() {
        let entry = SmartParser.document("Morgen 9 Uhr Paket abholen", link: "https://example.com/p", now: now, calendar: cal)
        XCTAssertEqual(entry.title, "Paket abholen")
        XCTAssertEqual(stamp(entry), "2026-12-23 09:00")
        XCTAssertEqual(entry.link, "https://example.com/p")
        XCTAssertEqual(entry.notes, "")
    }
}
