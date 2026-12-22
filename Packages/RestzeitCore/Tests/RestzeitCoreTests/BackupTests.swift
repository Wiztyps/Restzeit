import XCTest
@testable import RestzeitCore

final class BackupTests: XCTestCase {
    let cal = TestSupport.calendar
    typealias T = TestSupport
    let now = TestSupport.date(2026, 12, 3, 10)

    func makeItem(id: UUID = UUID(), title: String = "Ölwechsel", updatedAt: Date) -> ItemRecord {
        ItemRecord(
            id: id,
            title: title,
            notes: "Werkstatt; \"Müller\"\nTermin vereinbaren",
            schedule: ItemSchedule(
                kind: .task, dueDate: T.date(2027, 3, 3),
                rule: RepeatRule(mode: .afterCompletion, interval: 12, unit: .month),
                createdAt: T.date(2025, 1, 1)
            ),
            isPinned: true,
            symbolName: "car.fill",
            colorHex: "#FF9500",
            reminderOffsets: [0, 1440],
            categoryID: nil,
            updatedAt: updatedAt,
            sourceIdentifier: "ek:123",
            sourceName: "iCloud",
            completions: [
                CompletionEntry(id: UUID(), completedAt: T.date(2026, 3, 1), dueDate: T.date(2026, 2, 20), wasSkipped: false, note: nil)
            ]
        )
    }

    func testRoundTrip() throws {
        let category = CategoryRecord(id: UUID(), name: "Auto", colorHex: "#FF9500", symbolName: "car", sortOrder: 0)
        var item = makeItem(updatedAt: T.date(2026, 11, 1, 9, 15))
        item.categoryID = category.id
        let archive = BackupArchive(exportedAt: now, appVersion: "1.0 (1)", categories: [category], items: [item])

        let data = try archive.encoded()
        let decoded = try BackupArchive.decode(from: data)
        XCTAssertEqual(decoded, archive)
        XCTAssertEqual(decoded.completionCount, 1)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"formatVersion\" : 2"))
    }

    func testToleratesMissingFields() throws {
        let json = """
        {"items":[{"title":"Minimal","dueDate":"2026-12-24T12:00:00Z","kind":"zukunft"}]}
        """
        let archive = try BackupArchive.decode(from: Data(json.utf8))
        XCTAssertEqual(archive.items.count, 1)
        let item = archive.items[0]
        XCTAssertEqual(item.kind, .task)
        XCTAssertEqual(item.repeatMode, .once)
        XCTAssertTrue(item.isAllDay)
        XCTAssertEqual(item.anchorDate, item.dueDate)
        XCTAssertEqual(item.updatedAt, item.dueDate)
    }

    func testRejectsNewerFormatAndGarbage() {
        XCTAssertThrowsError(try BackupArchive.decode(from: Data("{\"formatVersion\": 99}".utf8))) { error in
            XCTAssertEqual(error as? BackupError, .newerFormat(99))
        }
        XCTAssertThrowsError(try BackupArchive.decode(from: Data("kein json".utf8))) { error in
            guard case .unreadable = error as? BackupError else { return XCTFail("falscher Fehler: \(error)") }
        }
    }

    func testRestorePlanMerge() {
        let updatedID = UUID(), keptID = UUID(), newID = UUID()
        let archive = BackupArchive(
            exportedAt: now, appVersion: "1.0",
            categories: [CategoryRecord(id: UUID(), name: "Neu", colorHex: "#000000", symbolName: "folder", sortOrder: 0)],
            items: [
                makeItem(id: updatedID, updatedAt: T.date(2026, 12, 1)),
                makeItem(id: keptID, updatedAt: T.date(2026, 10, 1)),
                makeItem(id: newID, updatedAt: T.date(2026, 10, 1))
            ]
        )
        let plan = RestorePlanner.plan(
            archive: archive,
            existingItems: [updatedID: T.date(2026, 11, 1), keptID: T.date(2026, 11, 1)],
            existingCategoryIDs: [],
            mode: .merge
        )
        XCTAssertFalse(plan.deletesExistingData)
        XCTAssertEqual(plan.itemsToUpdate.map(\.id), [updatedID])
        XCTAssertEqual(plan.itemsToInsert.map(\.id), [newID])
        XCTAssertEqual(plan.unchangedItemCount, 1)
        XCTAssertEqual(plan.categoriesToInsert.count, 1)
        XCTAssertEqual(plan.summary, "1 neu · 1 aktualisiert · 1 unverändert · 1 Listen neu")

        let replace = RestorePlanner.plan(archive: archive, existingItems: [:], existingCategoryIDs: [], mode: .replace)
        XCTAssertTrue(replace.deletesExistingData)
        XCTAssertEqual(replace.itemsToInsert.count, 3)
    }

    func testPruneKeepsNewestFiles() {
        let names = [
            "Restzeit-Sicherung-2026-12-01-0900.json", "Taskpilot-Sicherung-2026-12-03-0900.json",
            "Takt-Sicherung-2026-12-02-0900.json", "andere-datei.json", "Fremd-Sicherung-2026-11-01-0900.json"
        ]
        XCTAssertEqual(RestorePlanner.filesToPrune(names, keep: 2), ["Restzeit-Sicherung-2026-12-01-0900.json"])
        XCTAssertEqual(BackupArchive.fileName(for: T.date(2026, 12, 3, 18, 30), calendar: cal), "Taskpilot-Sicherung-2026-12-03-1830.json")
    }

    func testCSVExport() {
        let item = makeItem(updatedAt: now)
        let csv = CSVExporter.csv(items: [item], categoryNames: [:], now: now, calendar: cal)
        XCTAssertTrue(csv.hasPrefix("\u{FEFF}Titel;Art;Termin"))
        XCTAssertTrue(csv.contains("Ölwechsel;Aufgabe;03.03.2027;;12 Monate nach Erledigung;;Anstehend;In 90 Tagen;;1;"))
        XCTAssertTrue(csv.contains("\"Werkstatt; \"\"Müller\"\"\nTermin vereinbaren\""))
    }
}
