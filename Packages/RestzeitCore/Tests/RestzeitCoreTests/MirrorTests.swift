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

    func testOwnCopiesAreRecognizedByContent() {
        func copy(_ key: String, _ value: MirrorFields? = nil) -> MirrorRemote {
            MirrorRemote(key: key, containerID: "list", kind: .reminder, fields: value ?? fields(), modifiedAt: old)
        }
        func plan(_ locals: [MirrorLocal], _ remotes: [MirrorRemote], _ state: MirrorState = MirrorState(), missing: Set<String> = [], homes: Set<String> = ["list"]) -> MirrorPlan {
            MirrorPlanner.plan(locals: locals, remotes: remotes, state: state, missingKeys: missing, calendar: cal, homes: homes)
        }
        // Verknüpfung fehlt noch (anderes Gerät war schneller): verbinden statt doppelt anlegen.
        XCTAssertEqual(plan([local(fields(), key: nil)], [copy("ekr:a")]).actions, [.adopt(itemID: id, key: "ekr:a")])
        // Weicht nur eine Nebensache ab, gilt die jüngere Fassung.
        XCTAssertEqual(plan([local(fields { $0.notes = "neu" }, key: nil, at: newer)], [copy("ekr:a")]).actions,
                       [.updateRemote(itemID: id, key: "ekr:a", fields: [.notes])])

        // Zwei Geräte haben denselben Eintrag angelegt: Egal welche Kopie hier verknüpft ist, dieselbe bleibt.
        var linkedB = MirrorState()
        linkedB.bases["ekr:b"] = MirrorBase(itemID: id, containerID: "list", local: fields(), remote: fields(), syncedAt: old)
        for remotes in [[copy("ekr:a"), copy("ekr:b")], [copy("ekr:b"), copy("ekr:a")]] {
            let onB = plan([local(fields(), key: "ekr:b")], remotes, linkedB)
            XCTAssertEqual(Set(onB.actions.map(String.init(describing:))),
                           Set([MirrorAction.adopt(itemID: id, key: "ekr:a"), .deleteRemote(key: "ekr:b")].map(String.init(describing:))))
            XCTAssertTrue(onB.forgotten.isEmpty)
            XCTAssertEqual(plan([local(fields(), key: "ekr:a")], remotes).actions.filter { $0 != .adopt(itemID: id, key: "ekr:a") }, [.deleteRemote(key: "ekr:b")])
        }

        // Verknüpfte Kopie weg, gleiche ist da: umhängen, nicht löschen.
        let moved = plan([local(fields(), key: "ekr:b")], [copy("ekr:a")], linkedB, missing: ["ekr:b"])
        XCTAssertEqual(moved.actions, [.adopt(itemID: id, key: "ekr:a")])

        // Anderer Inhalt: ein neuer Eintrag.
        XCTAssertEqual(plan([local(fields(), key: "ekr:b")], [copy("ekr:b"), copy("ekr:c", fields("Anderes"))], linkedB).actions, [.createLocal(key: "ekr:c")])

        // Zwei gleiche Einträge mit je eigener Kopie sind Absicht.
        let second = UUID()
        var both = linkedB
        both.bases["ekr:a"] = MirrorBase(itemID: second, containerID: "list", local: fields(), remote: fields(), syncedAt: old)
        let twice = [local(fields(), key: "ekr:b"), MirrorLocal(itemID: second, key: "ekr:a", containerID: "list", kind: .reminder, fields: fields(), modifiedAt: old)]
        XCTAssertTrue(plan(twice, [copy("ekr:a"), copy("ekr:b")], both).actions.isEmpty)
    }

    /// Derselbe Termin steht schon in Restzeit und in einem fremden Kalender: verbinden, nicht verdoppeln.
    func testSameEntryInOtherCalendarsIsLinkedOnce() {
        func foreign(_ key: String = "ekr:a", in container: String = "privat", _ value: MirrorFields? = nil, writable: Bool = true) -> MirrorRemote {
            MirrorRemote(key: key, containerID: container, kind: .reminder, fields: value ?? fields(), modifiedAt: newer, isWritable: writable)
        }
        func plan(_ locals: [MirrorLocal], _ remotes: [MirrorRemote], _ state: MirrorState = MirrorState(), homes: Set<String> = ["list"]) -> [MirrorAction] {
            MirrorPlanner.plan(locals: locals, remotes: remotes, state: state, missingKeys: [], calendar: cal, homes: homes).actions
        }
        XCTAssertEqual(plan([local(fields(), key: nil)], [foreign()]), [.adopt(itemID: id, key: "ekr:a")])
        XCTAssertEqual(plan([local(fields(), key: nil)], [foreign(writable: false)]), [.adopt(itemID: id, key: "ekr:a")])
        // Steht er dort und in „Restzeit“, zählt der fremde Kalender; die eigene Kopie ist dann ein eigener Fund.
        XCTAssertEqual(plan([local(fields(), key: nil)], [foreign("ekr:0", in: "list"), foreign()]).first, .createLocal(key: "ekr:0"))
        // Ohne Automatik zählt nur die Liste, mit der verbunden ist.
        XCTAssertEqual(plan([local(fields(), key: nil)], [foreign(in: "list")], homes: []), [.adopt(itemID: id, key: "ekr:a")])
        XCTAssertEqual(plan([local(fields(), key: nil)], [foreign()], homes: []), [.createLocal(key: "ekr:a"), .createRemote(itemID: id)])
        // Schon verknüpft: Ein zweiter gleicher Termin ist Absicht, dort wird nichts gelöscht.
        var linked = MirrorState()
        linked.bases["ekr:b"] = MirrorBase(itemID: id, containerID: "privat", local: fields(), remote: fields(), syncedAt: old)
        XCTAssertEqual(plan([MirrorLocal(itemID: id, key: "ekr:b", containerID: "privat", kind: .reminder, fields: fields(), modifiedAt: old)],
                            [foreign("ekr:b"), foreign("ekr:a")], linked), [.createLocal(key: "ekr:a")])
        // Notizen gehen nicht verloren, egal welche Seite jünger ist. In fremde Kalender kommen sie aber nicht von selbst.
        let mine = fields { $0.notes = "Karte mitnehmen" }
        for date in [old, newest] {
            XCTAssertEqual(plan([local(mine, key: nil, at: date)], [foreign()]), [.adopt(itemID: id, key: "ekr:a")])
            XCTAssertEqual(plan([local(mine, key: nil, at: date)], [foreign("ekr:a", fields { $0.notes = "2. Stock" })]), [.adopt(itemID: id, key: "ekr:a")])
        }
        XCTAssertEqual(plan([local(mine, key: nil)], [foreign(writable: false)]), [.adopt(itemID: id, key: "ekr:a")])
        let theirs = fields { $0.notes = "2. Stock"; $0.priority = .high }
        XCTAssertEqual(plan([local(fields { $0.link = "https://praxis.example" }, key: nil, at: newest)], [foreign("ekr:a", theirs)]),
                       [.updateLocal(itemID: id, key: "ekr:a", fields: [.notes, .priority])])
        // Wer die Notiz danach ändert, meint beide Seiten.
        var joined = MirrorState()
        joined.bases["ekr:a"] = MirrorBase(itemID: id, containerID: "privat", local: mine, remote: fields(), syncedAt: old)
        let own = { (value: MirrorFields) in MirrorLocal(itemID: self.id, key: "ekr:a", containerID: "privat", kind: .reminder, fields: value, modifiedAt: self.newest) }
        XCTAssertTrue(plan([own(mine)], [foreign()], joined).isEmpty)
        XCTAssertEqual(plan([own(fields { $0.notes = "Karte und Befund" })], [foreign()], joined), [.updateRemote(itemID: id, key: "ekr:a", fields: [.notes])])
        // In der eigenen Liste ergänzen sich beide Seiten.
        XCTAssertEqual(plan([local(mine, key: nil)], [foreign("ekr:0", in: "list")]), [.updateRemote(itemID: id, key: "ekr:0", fields: [.notes])])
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

    func testOlderStateWithoutListStillLoads() throws {
        var state = MirrorState()
        state.bases["ek:1"] = MirrorBase(itemID: id, containerID: "cal", local: fields(), remote: fields(), syncedAt: old, listID: id)
        let data = try state.encoded()
        XCTAssertEqual(MirrorState.decode(data).bases["ek:1"]?.listID, id)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var bases = try XCTUnwrap(json["bases"] as? [String: [String: Any]])
        XCTAssertNotNil(bases["ek:1"]?.removeValue(forKey: "listID"))
        json["bases"] = bases
        let older = MirrorState.decode(try JSONSerialization.data(withJSONObject: json))
        XCTAssertNotNil(older.bases["ek:1"])
        XCTAssertNil(older.bases["ek:1"]?.listID)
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
