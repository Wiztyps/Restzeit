import XCTest
@testable import RestzeitCore

final class SymbolGuesserTests: XCTestCase {
    private func symbol(_ title: String, _ kind: ItemKind = .task) -> String {
        SymbolGuesser.symbol(for: title, kind: kind)
    }

    func testCommonTitles() {
        XCTAssertEqual(symbol("Geburtstag Anna", .event), "gift.fill")
        XCTAssertEqual(symbol("Termin beim Zahnarzt"), "cross.case.fill")
        XCTAssertEqual(symbol("Ölwechsel"), "car.fill")
        XCTAssertEqual(symbol("Steuererklärung abgeben"), "eurosign.circle.fill")
        XCTAssertEqual(symbol("Wasserfilter wechseln"), "drop.fill")
        XCTAssertEqual(symbol("Rauchmelder testen"), "wrench.and.screwdriver.fill")
        XCTAssertEqual(symbol("Urlaub am Meer", .event), "airplane")
    }

    func testCompoundWordsMatchInside() {
        XCTAssertEqual(symbol("Augenarzt"), "cross.case.fill")
        XCTAssertEqual(symbol("Handyvertrag kündigen"), "doc.text.fill")
    }

    func testLongestKeywordWins() {
        // „Tierarzt“ ist genauer als „Arzt“.
        XCTAssertEqual(symbol("Tierarzt mit Bello"), "pawprint.fill")
        // „Operation“ ist keine Oper.
        XCTAssertEqual(symbol("Knie-Operation", .event), "cross.case.fill")
        // „Garantie“/„Ablauf“ ist kein Lauftraining.
        XCTAssertEqual(symbol("Garantie-Ablauf Waschmaschine"), "doc.text.fill")
        XCTAssertEqual(symbol("Reisepass verlängern"), "doc.text.fill")
        XCTAssertEqual(symbol("Karatetraining"), "figure.run")
        XCTAssertEqual(symbol("Passwort ändern"), "laptopcomputer")
    }

    func testShortKeywordsOnlyAtWordStart() {
        XCTAssertEqual(symbol("Treffen im Juni", .event), "calendar")
        XCTAssertEqual(symbol("Laborwerte besprechen"), "checklist")
        XCTAssertEqual(symbol("Netflix-Abo"), "doc.text.fill")
        XCTAssertEqual(symbol("Uni-Bibliothek: Bücher zurückgeben"), "graduationcap.fill")
        XCTAssertEqual(symbol("TÜV-Termin"), "car.fill")
    }

    func testIgnoresCase() {
        XCTAssertEqual(symbol("WEIHNACHTSGESCHENKE KAUFEN"), "snowflake")
    }

    func testFallbackDependsOnKind() {
        XCTAssertEqual(symbol("Irgendwas", .task), "checklist")
        XCTAssertEqual(symbol("Irgendwas", .event), "calendar")
        XCTAssertEqual(symbol("", .event), "calendar")
    }
}
