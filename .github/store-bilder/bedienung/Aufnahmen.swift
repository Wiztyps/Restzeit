import XCTest

/// Bedient den Home-Bildschirm des Simulators: legt zwei Widgets ab und nimmt sie auf, dazu den Sperrbildschirm.
@MainActor
final class Aufnahmen: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private func wert(_ name: String) -> String { ProcessInfo.processInfo.environment[name] ?? "" }
    private var app: XCUIApplication { XCUIApplication(bundleIdentifier: wert("KENNUNG")) }
    private var nummer = 0

    override func setUp() async throws { continueAfterFailure = true }

    private func foto(_ name: String) {
        let ordner = URL(fileURLWithPath: wert("ORDNER"))
        let ziel = ordner.appendingPathComponent(name + ".png")
        do { try XCUIScreen.main.screenshot().pngRepresentation.write(to: ziel); print("BILD \(name)") } catch { print("BILD fehlt \(name): \(error)") }
    }
    /// Zwischenstand zum Nachsehen, falls etwas hakt.
    private func spur(_ name: String) { nummer += 1; foto("spur-\(String(format: "%02d", nummer))-\(name)") }

    private func starten(_ bild: String) {
        let app = app
        app.launchArguments = ["-bild", bild, "-sprache", wert("SPRACHE")]
        app.launch()
        Thread.sleep(forTimeInterval: 9)
    }
    private func knopf(_ namen: [String], warten: TimeInterval = 6) -> XCUIElement? {
        let treffer = home.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", namen, namen)).firstMatch
        return treffer.waitForExistence(timeout: warten) ? treffer : nil
    }

    func testWidgets() throws {
        starten("alles")
        XCUIDevice.shared.press(.home); Thread.sleep(forTimeInterval: 2)
        spur("home")
        widget(seite: 1)   // Ablaufende Zeit, mittel
        widget(seite: 7)   // Anstehend, groß
        if let fertig = knopf(["Fertig", "Done"]) { fertig.tap() }
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.press(.home); Thread.sleep(forTimeInterval: 3)
        foto("widgets")
    }

    /// Die Galerie zeigt je Widget erst klein, dann mittel, dann groß, in der Reihenfolge des Bundles.
    private func widget(seite: Int) {
        if knopf(["Bearbeiten", "Edit"], warten: 1) == nil {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.76)).press(forDuration: 2.2)
            Thread.sleep(forTimeInterval: 1.5)
        }
        spur("bearbeiten")
        guard let bearbeiten = knopf(["Bearbeiten", "Edit"]) else { print("BILD kein Bearbeiten"); print("BILD \(home.buttons.allElementsBoundByIndex.prefix(40).map(\.label))"); return }
        bearbeiten.tap(); Thread.sleep(forTimeInterval: 1)
        spur("menue")
        guard let neu = knopf(["Widget hinzufügen", "Add Widget"]) else { print("BILD kein Hinzufügen"); return }
        neu.tap(); Thread.sleep(forTimeInterval: 3)
        spur("galerie")
        let suche = home.searchFields.firstMatch
        guard suche.waitForExistence(timeout: 8) else { print("BILD keine Suche"); return }
        suche.tap(); Thread.sleep(forTimeInterval: 1); suche.typeText("Taskpilot"); Thread.sleep(forTimeInterval: 3)
        spur("suche")
        let treffer = home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Taskpilot' AND NOT (elementType IN {45, 49})"))
        print("BILD Treffer \(treffer.allElementsBoundByIndex.prefix(12).map { "\($0.elementType.rawValue):\($0.label):\($0.frame)" })")
        // Der Eintrag in der Trefferliste steht unter dem Suchfeld.
        let unten = treffer.allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > suche.frame.maxY && $0.frame.height < 200 }
        if let unten { unten.tap() } else { home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.27)).tap() }
        Thread.sleep(forTimeInterval: 2.5)
        spur("auswahl")
        for _ in 0..<seite {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).press(forDuration: 0.05, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)))
            Thread.sleep(forTimeInterval: 0.9)
        }
        spur("groesse")
        guard let hin = knopf(["Widget hinzufügen", "Add Widget", " Widget hinzufügen", " Add Widget"]) else {
            print("BILD kein Knopf: \(home.buttons.allElementsBoundByIndex.map(\.label))"); return
        }
        hin.tap(); Thread.sleep(forTimeInterval: 2.5)
        spur("abgelegt")
    }

    func testSperrbildschirm() throws {
        starten("sperre")
        Thread.sleep(forTimeInterval: 20)
        foto("sperre-app")
        for name in ["Erlauben", "Allow"] where home.buttons[name].exists { print("BILD Frage \(name)"); home.buttons[name].tap(); Thread.sleep(forTimeInterval: 8) }
        XCUIDevice.shared.press(.home); Thread.sleep(forTimeInterval: 8)
        foto("insel")
        let taste = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: taste) else { print("BILD keine Seitentaste"); return }
        _ = XCUIDevice.shared.perform(taste); Thread.sleep(forTimeInterval: 2)
        _ = XCUIDevice.shared.perform(taste); Thread.sleep(forTimeInterval: 8)
        foto("sperre")
        print("BILD Knöpfe \(home.buttons.allElementsBoundByIndex.prefix(20).map(\.label))")
        for name in ["Erlauben", "Allow", "Immer erlauben", "Always Allow"] where home.buttons[name].exists { home.buttons[name].tap(); Thread.sleep(forTimeInterval: 2); foto("sperre-erlaubt"); break }
    }
}
