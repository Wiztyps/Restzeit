import Foundation
import RestzeitCore
import SwiftData

/// „Zuletzt gelöscht“: hebt Einträge samt Verlauf 30 Tage auf (`TrashPolicy`), mit iCloud auf allen Geräten.
///
/// Aufgehoben wird, was jemand gelöscht hat, hier oder in Kalender und Erinnerungen. Was die App selbst aufräumt
/// (vergangene Kalendertermine, abgeschaltete Kalender, Beispiele), kommt nicht hierher.
@MainActor
enum TrashBin {
    /// Vor dem Löschen aufrufen. Gespeichert wird zusammen mit der Löschung.
    static func keep(_ item: CountdownItem, in context: ModelContext) {
        guard !(item.sourceIdentifier ?? "").hasPrefix(SampleData.sourcePrefix),
              let data = try? item.record.encoded() else { return }
        remove(id: item.id, in: context)
        context.insert(DeletedEntry(id: item.id, title: item.title, recordData: data))
    }

    static func record(of entry: DeletedEntry) -> ItemRecord? { try? ItemRecord.decode(entry.recordData) }

    /// Holt einen Eintrag zurück. Liefert `false`, wenn er sich nicht mehr lesen lässt.
    @discardableResult
    static func restore(_ entry: DeletedEntry, in context: ModelContext) -> Bool {
        guard let record = record(of: entry) else { return false }
        if ItemActions.item(with: record.id, in: context) == nil {
            ItemActions.reinsert(record, in: context)
        } else {
            // Auf einem anderen Gerät schon zurückgeholt
            remove(id: record.id, in: context)
            ItemActions.save(context)
        }
        return true
    }

    static func delete(_ entries: [DeletedEntry], in context: ModelContext) {
        for entry in entries { context.delete(entry) }
        ItemActions.save(context)
    }

    /// Ohne zu speichern, das übernimmt der Aufrufer.
    static func remove(id: UUID, in context: ModelContext) {
        let descriptor = FetchDescriptor<DeletedEntry>(predicate: #Predicate { $0.id == id })
        for entry in (try? context.fetch(descriptor)) ?? [] { context.delete(entry) }
    }

    /// Räumt Abgelaufenes weg und doppelt Vorhandenes, wenn zwei Geräte denselben Eintrag gelöscht haben.
    /// Liefert `true`, wenn sich etwas geändert hat.
    static func cleanUp(in context: ModelContext, now: Date = .now) -> Bool {
        let entries = (try? context.fetch(FetchDescriptor<DeletedEntry>(sortBy: [SortDescriptor(\.deletedAt, order: .reverse)]))) ?? []
        var seen = Set<UUID>()
        var changed = false
        for entry in entries
        where !seen.insert(entry.id).inserted || TrashPolicy.isExpired(deletedAt: entry.deletedAt, now: now, calendar: AppFormat.calendar) {
            context.delete(entry)
            changed = true
        }
        return changed
    }
}
