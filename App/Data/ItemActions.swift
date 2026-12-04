import Foundation
import RestzeitCore
import SwiftData

/// Alle Änderungen an Einträgen laufen hier zusammen – so bleiben Verlauf,
/// Änderungsdatum (wichtig für Sync und Sicherung) und Widgets konsistent.
@MainActor
enum ItemActions {
    static var calendar: Calendar { AppFormat.calendar }

    /// Erledigt eine Aufgabe. Wiederkehrende Aufgaben erhalten ihren nächsten Termin.
    @discardableResult
    static func complete(_ item: CountdownItem, at date: Date = .now, note: String? = nil, in context: ModelContext) -> CompletionOutcome? {
        guard item.kind == .task, !item.isCompleted else { return nil }
        let outcome = item.schedule.completing(at: date, calendar: calendar)
        let record = CompletionRecord(completedAt: date, dueDate: outcome.dueDateAtCompletion, note: note)
        context.insert(record)
        record.item = item
        item.schedule = outcome.updated
        item.touch()
        save(context)
        return outcome
    }

    /// Überspringt den aktuellen Termin einer wiederkehrenden Aufgabe.
    @discardableResult
    static func skip(_ item: CountdownItem, in context: ModelContext) -> Date? {
        guard let updated = item.schedule.skipping(calendar: calendar) else { return nil }
        let record = CompletionRecord(completedAt: .now, dueDate: item.dueDate, wasSkipped: true)
        context.insert(record)
        record.item = item
        item.schedule = updated
        item.touch()
        save(context)
        return updated.dueDate
    }

    /// Springt bei festem Rhythmus auf den nächsten Termin ab heute.
    static func catchUp(_ item: CountdownItem, in context: ModelContext) {
        item.schedule = item.schedule.catchingUp(now: .now, calendar: calendar)
        item.touch()
        save(context)
    }

    static func postpone(_ item: CountdownItem, to date: Date, in context: ModelContext) {
        item.schedule = item.schedule.postponed(to: date, calendar: calendar)
        item.touch()
        save(context)
    }

    /// Macht die letzte Erledigung bzw. das letzte Überspringen rückgängig.
    @discardableResult
    static func undoLastCompletion(_ item: CountdownItem, in context: ModelContext) -> Bool {
        let history = item.history
        guard let last = history.first else { return false }
        var schedule = item.schedule
        schedule.dueDate = last.dueDate
        if schedule.rule.mode == .afterCompletion || schedule.rule.mode == .once {
            schedule.anchorDate = last.dueDate
        }
        schedule.isCompleted = false
        schedule.completedAt = nil
        schedule.lastCompletedAt = history.dropFirst().first(where: { !$0.wasSkipped })?.completedAt
        item.schedule = schedule
        context.delete(last)
        item.touch()
        save(context)
        return true
    }

    /// Archiviert ein Ereignis bzw. öffnet einen erledigten Eintrag wieder.
    static func setArchived(_ item: CountdownItem, _ archived: Bool, in context: ModelContext) {
        if archived {
            item.isCompleted = true
            item.completedAt = .now
        } else {
            item.schedule = item.schedule.reopened()
        }
        item.touch()
        save(context)
    }

    static func togglePin(_ item: CountdownItem, in context: ModelContext) {
        item.isPinned.toggle()
        item.touch()
        save(context)
    }

    static func delete(_ item: CountdownItem, in context: ModelContext) {
        let id = item.id
        context.delete(item)
        save(context)
        Task { await PendingActionQueue.removeScheduledReminders(for: id) }
    }

    /// Stellt einen gelöschten Eintrag wieder her („Rückgängig“ nach dem Löschen).
    static func reinsert(_ record: ItemRecord, in context: ModelContext) {
        let item = CountdownItem(title: record.title, schedule: record.schedule)
        context.insert(item)
        item.apply(record)
        if let categoryID = record.categoryID {
            let descriptor = FetchDescriptor<ItemCategory>(predicate: #Predicate { $0.id == categoryID })
            item.category = try? context.fetch(descriptor).first
        }
        for entry in record.completions {
            let completion = CompletionRecord(completedAt: entry.completedAt, dueDate: entry.dueDate, wasSkipped: entry.wasSkipped, note: entry.note)
            completion.id = entry.id
            context.insert(completion)
            completion.item = item
        }
        save(context)
    }

    @discardableResult
    static func duplicate(_ item: CountdownItem, in context: ModelContext) -> CountdownItem {
        var schedule = item.schedule
        schedule.isCompleted = false
        schedule.completedAt = nil
        schedule.lastCompletedAt = nil
        schedule.createdAt = .now
        let copy = CountdownItem(
            title: "\(item.title) (Kopie)",
            schedule: schedule,
            notes: item.notes,
            symbolName: item.symbolName,
            colorHex: item.colorHex,
            reminderOffsets: item.reminderOffsets
        )
        context.insert(copy)
        copy.category = item.category
        save(context)
        return copy
    }

    /// Übernimmt Aktionen aus Widgets und Kurzbefehlen.
    @discardableResult
    static func applyPendingActions(in context: ModelContext) -> Int {
        let actions = SharedStore.takePendingActions()
        guard !actions.isEmpty else { return 0 }
        var applied = 0
        for action in actions.sorted(by: { $0.date < $1.date }) {
            let targetID = action.itemID
            let descriptor = FetchDescriptor<CountdownItem>(predicate: #Predicate { $0.id == targetID })
            guard let item = try? context.fetch(descriptor).first else { continue }
            switch action.kind {
            case .complete:
                if complete(item, at: action.date, in: context) != nil { applied += 1 }
            case .skip:
                if skip(item, in: context) != nil { applied += 1 }
            }
        }
        return applied
    }

    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            print("Speichern fehlgeschlagen: \(error)")
        }
    }
}

/// Wartung nach Synchronisation und Wiederherstellung.
@MainActor
enum Maintenance {
    /// Führt doppelte Kategorien (gleicher Name) und doppelte Einträge (gleiche ID) zusammen.
    /// Das kann passieren, wenn auf zwei Geräten vor dem ersten Sync Daten angelegt werden.
    static func removeDuplicates(in context: ModelContext) {
        var changed = false

        if let categories = try? context.fetch(FetchDescriptor<ItemCategory>(sortBy: [SortDescriptor(\.createdAt)])) {
            var keep: [String: ItemCategory] = [:]
            for category in categories {
                let key = category.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if let existing = keep[key] {
                    for item in category.items ?? [] { item.category = existing }
                    context.delete(category)
                    changed = true
                } else {
                    keep[key] = category
                }
            }
        }

        if let items = try? context.fetch(FetchDescriptor<CountdownItem>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])) {
            var seen = Set<UUID>()
            for item in items {
                if seen.contains(item.id) {
                    context.delete(item)
                    changed = true
                } else {
                    seen.insert(item.id)
                }
            }
        }

        if changed { ItemActions.save(context) }
    }
}
