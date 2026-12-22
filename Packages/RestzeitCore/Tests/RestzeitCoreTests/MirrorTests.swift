import XCTest
@testable import RestzeitCore

final class MirrorTests: XCTestCase {
    typealias T = TestSupport
    let cal = TestSupport.calendar
    let old = TestSupport.date(2026, 12, 20, 9)
    let newer = TestSupport.date(2026, 12, 21, 9)
    let newest = TestSupport.date(2026, 12, 22, 9)
    let id = UUID()

    private func fields(_ title: String = "Filter", _ change: (inout MirrorFields) -> Void = { _ in }) -> MirrorFields {
        var value = MirrorFields(title: title, dueDate: T.date(2026, 12, 24))
        change(&value)
        return value
    }

    private func local(_ fields: MirrorFields, key: String? = "ekr:1", at date: Date? = nil) -> MirrorLocal {
        MirrorLocal(itemID: id, key: key, containerID: "list", kind: .reminder, fields: fields, modifiedAt: date ?? old)
    }

    private func remote(_ fields: MirrorFields, at date: Date? = nil, complex: Bool = false, writable: Bool = true, kind: MirrorKind = .reminder) -> MirrorRemote {
        MirrorRemote(key: "ekr:1", containerID: "list", kind: kind, fields: fields, modifiedAt: date ?? old, isComplexSeries: complex, isWritable: writable)
    }

    private func state(_ local: MirrorFields, _ remote: MirrorFields? = nil) -> MirrorState {
        MirrorState(bases: ["ekr:1": MirrorBase(itemID: id, containerID: "list", local: local, remote: remote ?? local, syncedAt: old)])
    }

    private func plan(_ locals: [MirrorLocal], _ remotes: [MirrorRemote], _ state: MirrorState = MirrorState(), missing: Set<String> = []) -> MirrorPlan {
        MirrorPlanner.plan(locals: locals, remotes: remotes, state: state, missingKeys: missing, calendar: cal)
    }

    func testNewOnEitherSide() {
        XCTAssertEqual(plan([], [remote(fields())]).actions, [.createLocal(key: "ekr:1")])
        XCTAssertEqual(plan([local(fields(), key: nil)], []).actions, [.createRemote(itemID: id)])
        XCTAssertTrue(plan([], [remote(fields { $0.isCompleted = true })]).actions.isEmpty, "Erledigtes nicht nachträglich holen")
        XCTAssertTrue(plan([local(fields { $0.isCompleted = true }, key: nil)], []).actions.isEmpty)
    }

    func testNothingChanged() {
        XCTAssertTrue(plan([local(fields())], [remote(fields())], state(fields())).actions.isEmpty)
    }

    func testChangeTravelsInTheRightDirection() {
        XCTAssertEqual(plan([local(fields())], [remote(fields("Neu"), at: newer)], state(fields())).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.title])])
        XCTAssertEqual(plan([local(fields("Neu"), at: newer)], [remote(fields())], state(fields())).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.title])])
    }

    func testDifferentFieldsMergeAndSameFieldNewerWins() {
        let mine = fields("Mein Titel")
        let theirs = fields { $0.notes = "Notiz aus Erinnerungen" }
        XCTAssertEqual(plan([local(mine, at: newer)], [remote(theirs, at: newest)], state(fields())).actions, [
            .updateLocal(itemID: id, key: "ekr:1", fields: [.notes]),
            .updateRemote(itemID: id, key: "ekr:1", fields: [.title])
        ])
        XCTAssertEqual(plan([local(fields("A"), at: newest)], [remote(fields("B"), at: newer)], state(fields())).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.title])])
        XCTAssertEqual(plan([local(fields("A"), at: newer)], [remote(fields("B"), at: newest)], state(fields())).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.title])])
        XCTAssertEqual(plan([local(fields("C"), at: newer)], [remote(fields("C"), at: newest)], state(fields())).actions,
                       [.adopt(itemID: id, key: "ekr:1")], "Beide gleich geändert: nur merken")
    }

    func testUnsupportedFieldsNeverBounceBack() {
        // Der Ort lässt sich in Erinnerungen nicht speichern – er darf dadurch nicht verloren gehen.
        let withPlace = fields { $0.location = "Keller" }
        XCTAssertTrue(plan([local(withPlace)], [remote(fields())], state(withPlace, fields())).actions.isEmpty)
        // Ein Feld, das die Gegenseite beim Speichern verworfen hat, löst ebenfalls nichts aus.
        let withLink = fields { $0.link = "https://example.com" }
        XCTAssertTrue(plan([local(withLink)], [remote(fields())], state(withLink, fields())).actions.isEmpty)
    }

    func testCheckingOff() {
        let done = fields { $0.isCompleted = true }
        XCTAssertEqual(plan([local(done, at: newer)], [remote(fields())], state(fields())).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.completion])])
        XCTAssertEqual(plan([local(fields())], [remote(done, at: newer)], state(fields())).actions,
                       [.completeLocal(itemID: id, key: "ekr:1", nextDue: nil)])
        XCTAssertEqual(plan([local(fields(), at: newest)], [remote(done)], state(done)).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.completion])], "wieder geöffnet")
    }

    func testSeriesCheckedOffInReminders() {
        let weekly = RepeatRule(mode: .fixed, interval: 1, unit: .week)
        let before = fields { $0.rule = weekly }
        let after = fields { $0.rule = weekly; $0.dueDate = T.date(2026, 12, 31) }
        XCTAssertEqual(plan([local(before)], [remote(after, at: newer)], state(before)).actions,
                       [.completeLocal(itemID: id, key: "ekr:1", nextDue: T.date(2026, 12, 31))])
        let moved = fields { $0.rule = weekly; $0.dueDate = T.date(2026, 12, 27) }
        XCTAssertEqual(plan([local(before)], [remote(moved, at: newer)], state(before)).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.date])], "nur verschoben, nicht erledigt")
    }

    func testComplexSeriesAndReadOnlyCalendars() {
        let moved = fields { $0.dueDate = T.date(2026, 12, 28) }
        XCTAssertTrue(plan([local(moved, at: newer)], [remote(fields(), complex: true)], state(fields())).actions.isEmpty)
        XCTAssertEqual(plan([local(fields("Neu"), at: newer)], [remote(fields(), writable: false)], state(fields())).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.title])], "schreibgeschützt: Kalender gilt")
    }

    func testDeletions() {
        XCTAssertEqual(plan([local(fields())], [], state(fields()), missing: ["ekr:1"]).actions,
                       [.deleteLocal(itemID: id, key: "ekr:1")])
        XCTAssertTrue(plan([local(fields())], [], state(fields())).actions.isEmpty, "außerhalb des Zeitraums ist nicht gelöscht")
        XCTAssertTrue(plan([local(fields { $0.isCompleted = true })], [], state(fields()), missing: ["ekr:1"]).actions.isEmpty,
                      "Erledigtes bleibt als Verlauf")

        var requested = state(fields())
        requested.deletionRequests = ["ekr:1"]
        XCTAssertEqual(plan([], [remote(fields())], requested).actions, [.deleteRemote(key: "ekr:1")])
        var ignored = MirrorState()
        ignored.ignored = ["ekr:1"]
        XCTAssertTrue(plan([], [remote(fields())], ignored).actions.isEmpty)
    }

    func testDeletedOnAnotherDevice() {
        // Hier verknüpft, aber über iCloud verschwunden: Der Eintrag darf nicht wieder auftauchen.
        let elsewhere = plan([], [remote(fields())], state(fields()))
        XCTAssertTrue(elsewhere.actions.isEmpty)
        XCTAssertEqual(elsewhere.forgotten, ["ekr:1"])

        // Ist er doch wieder da (Rückgängig, Sicherung), läuft der Abgleich weiter.
        var ignored = MirrorState()
        ignored.ignored = ["ekr:1"]
        XCTAssertEqual(plan([local(fields())], [remote(fields())], ignored).actions, [.adopt(itemID: id, key: "ekr:1")])

        // Fehlt fast alles, war es keine Absicht.
        var many = MirrorState()
        var remotes: [MirrorRemote] = []
        for index in 0..<8 {
            let key = "ekr:\(index)"
            many.bases[key] = MirrorBase(itemID: UUID(), containerID: "list", local: fields(), remote: fields(), syncedAt: old)
            remotes.append(MirrorRemote(key: key, containerID: "list", kind: .reminder, fields: fields(), modifiedAt: old, isComplexSeries: false, isWritable: true))
        }
        let all = plan([], remotes, many)
        XCTAssertEqual(all.actions.count, 8)
        XCTAssertTrue(all.forgotten.isEmpty)
    }

    func testManyMissingEntriesAreHeldBack() {
        var state = MirrorState()
        var locals: [MirrorLocal] = []
        for index in 0..<12 {
            let key = "ek:\(index)", itemID = UUID()
            state.bases[key] = MirrorBase(itemID: itemID, containerID: "cal", local: fields(), remote: fields(), syncedAt: old)
            locals.append(MirrorLocal(itemID: itemID, key: key, containerID: "cal", kind: .event, fields: fields(), modifiedAt: old))
        }
        let all = plan(locals, [], state, missing: Set(state.bases.keys))
        XCTAssertTrue(all.actions.isEmpty)
        XCTAssertEqual(all.heldDeletions.count, 12)
        let two = plan(locals, [], state, missing: ["ek:1", "ek:2"])
        XCTAssertEqual(two.actions.count, 2)
        XCTAssertTrue(two.heldDeletions.isEmpty)
    }

    func testFirstLinkOfImportedCopy() {
        XCTAssertEqual(plan([local(fields())], [remote(fields())]).actions, [.adopt(itemID: id, key: "ekr:1")])
        XCTAssertEqual(plan([local(fields("Alt"))], [remote(fields("Neu"), at: newer)]).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.title])])
        XCTAssertEqual(plan([local(fields("Neu"), at: newest)], [remote(fields("Alt"), at: newer)]).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.title])])
    }

    func testCheckmarkInCalendarTitle() {
        XCTAssertEqual(CalendarCheckmark.title("Miete", isCompleted: true), "✓ Miete")
        XCTAssertEqual(CalendarCheckmark.title("✓ Miete", isCompleted: true), "✓ Miete")
        XCTAssertEqual(CalendarCheckmark.title("✓ Miete", isCompleted: false), "Miete")
        XCTAssertTrue(CalendarCheckmark.split("✅ Miete").isCompleted)
        XCTAssertEqual(CalendarCheckmark.split("Miete").title, "Miete")
    }

    func testStateSurvivesStorage() throws {
        var value = state(fields())
        value.ignored = ["ek:9"]
        value.lastSync = newest
        XCTAssertEqual(MirrorState.decode(try value.encoded()), value)
        XCTAssertEqual(MirrorState.decode(Data("kaputt".utf8)), MirrorState())
    }

    // MARK: Kalenderserien

    func testRunningCalendarSeriesIsNotACompletion() {
        let weekly = RepeatRule(mode: .fixed, interval: 1, unit: .week)
        let before = fields { $0.rule = weekly }
        let after = fields { $0.rule = weekly; $0.dueDate = T.date(2026, 12, 31) }
        // Eine Aufgabe in einem Kalender bleibt überfällig stehen, auch wenn die Serie weiterläuft.
        let actions = plan([local(before)], [remote(after, at: newer, kind: .event)], state(before)).actions
        XCTAssertEqual(actions, [.updateLocal(itemID: id, key: "ekr:1", fields: [.date])])
        // In den Erinnerungen bedeutet derselbe Sprung: abgehakt.
        XCTAssertEqual(plan([local(before)], [remote(after, at: newer)], state(before)).actions,
                       [.completeLocal(itemID: id, key: "ekr:1", nextDue: T.date(2026, 12, 31))])
    }

    func testCalendarEntryKeepsItsDate() {
        let base = fields()
        let withoutDate = fields { $0.dueDate = nil }
        XCTAssertEqual(plan([local(withoutDate, at: newest)], [remote(base, kind: .event)], state(base)).actions,
                       [.updateLocal(itemID: id, key: "ekr:1", fields: [.date])])
        XCTAssertEqual(plan([local(withoutDate, at: newest)], [remote(base)], state(base)).actions,
                       [.updateRemote(itemID: id, key: "ekr:1", fields: [.date])], "Erinnerungen dürfen ohne Termin sein")
    }

    func testSameSeries() {
        func same(_ a: Date, _ b: Date, _ unit: IntervalUnit, _ interval: Int = 1) -> Bool {
            MirrorPlanner.isSameSeries(a, b, rule: RepeatRule(mode: .fixed, interval: interval, unit: unit), calendar: cal)
        }
        XCTAssertTrue(same(T.date(2026, 12, 1), T.date(2026, 12, 29), .week))
        XCTAssertFalse(same(T.date(2026, 12, 1), T.date(2026, 12, 8), .week, 2))
        XCTAssertTrue(same(T.date(2026, 10, 15), T.date(2027, 1, 15), .month))
        XCTAssertFalse(same(T.date(2026, 10, 15), T.date(2027, 1, 16), .month))
        XCTAssertTrue(same(T.date(2020, 2, 14), T.date(2027, 2, 14), .year))
        XCTAssertFalse(MirrorPlanner.isSameSeries(T.date(2026, 12, 1), T.date(2026, 12, 8), rule: .once, calendar: cal))
    }
}
