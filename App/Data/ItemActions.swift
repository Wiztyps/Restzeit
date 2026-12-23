import Foundation
import RestzeitCore
import SwiftData

/// Alle Änderungen an Einträgen laufen hier zusammen – so bleiben Verlauf, Änderungsdatum
/// (wichtig für Sync, Abgleich und Sicherung), Punkte und Widgets konsistent.
@MainActor
enum ItemActions {
    static var calendar: Calendar { AppFormat.calendar }

    // MARK: Anlegen

    /// Legt einen Eintrag aus erkanntem Text an (Schnelleingabe, Teilen, Siri).
    @discardableResult
    static func create(
        from parsed: ParsedEntry,
        category: ItemCategory?,
        space: String = "",
        id: UUID = UUID(),
        createdAt: Date = .now,
        in context: ModelContext
    ) -> CountdownItem {
        var details = parsed.details
        details.space = space
        let item = CountdownItem(
            title: parsed.title,
            schedule: parsed.schedule(createdAt: createdAt),
            notes: parsed.notes,
            symbolName: SymbolGuesser.symbol(for: parsed.title, kind: parsed.kind),
            reminderOffsets: parsed.date == nil ? [] : AppSettings.defaultOffsets(isAllDay: parsed.isAllDay)
        )
        item.id = id
        item.details = details
        context.insert(item)
        item.category = category
        FreshItems.shared.add(item.id)
        save(context)
        return item
    }

    /// Übernimmt geteilte und per Siri diktierte Einträge aus dem Posteingang.
    @discardableResult
    static func applyInbox(in context: ModelContext) -> Int {
        let entries = SharedStore.takeInbox()
        guard !entries.isEmpty else { return 0 }
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        for entry in entries.sorted(by: { $0.createdAt < $1.createdAt }) {
            let category = categories.first { $0.id == entry.categoryID }
                ?? CategoryMatcher.match(entry.parsed.listName, in: categories)
            create(from: entry.parsed, category: category, space: entry.space, id: entry.id, createdAt: entry.createdAt, in: context)
        }
        return entries.count
    }

    // MARK: Erledigen

    /// Erledigt eine Aufgabe. Wiederkehrende Aufgaben erhalten ihren nächsten Termin.
    @discardableResult
    static func complete(_ item: CountdownItem, at date: Date = .now, note: String? = nil, in context: ModelContext) -> CompletionOutcome? {
        guard item.kind == .task, !item.isCompleted else { return nil }
        let outcome = item.schedule.completing(at: date, calendar: calendar)
        let record = CompletionRecord(
            completedAt: date, dueDate: outcome.dueDateAtCompletion, note: note, hadDueDate: item.hasDueDate
        )
        // Vor dem Speichern berechnen: Der Serienbonus vergleicht mit den früheren Erledigungen.
        RewardBook.credit(item: item, record: record, daysLate: outcome.daysLate, in: context)
        context.insert(record)
        record.item = item
        item.schedule = outcome.updated
        if outcome.nextDueDate != nil { item.checklistRaw = Checklist.reset(item.checklistRaw) }
        FreshItems.shared.remove(item.id)
        item.touch()
        let id = item.id
        save(context)
        // Alte Mitteilungen sofort weg; die Folgearbeiten planen den nächsten Termin neu.
        Task { await PendingActionQueue.removeScheduledReminders(for: id) }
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
        postpone([(item, date)], in: context)
    }

    /// Mehrere auf einmal, damit nur einmal gespeichert und abgeglichen wird.
    static func postpone(_ moves: [(item: CountdownItem, date: Date)], in context: ModelContext) {
        for move in moves {
            move.item.schedule = move.item.schedule.postponed(to: move.date, calendar: calendar)
            move.item.touch()
        }
        save(context)
    }

    /// Setzt Termine auf einen früheren Stand zurück („Rückgängig“ nach dem Verschieben).
    static func resetSchedules(_ schedules: [UUID: ItemSchedule], in context: ModelContext) {
        for (id, schedule) in schedules {
            guard let item = item(with: id, in: context) else { continue }
            item.schedule = schedule
            item.touch()
        }
        save(context)
    }

    /// Macht die letzte Erledigung bzw. das letzte Überspringen rückgängig.
    @discardableResult
    static func undoLastCompletion(_ item: CountdownItem, in context: ModelContext) -> Bool {
        let history = item.history
        guard let last = history.first else { return false }
        var schedule = item.schedule
        if last.hadDueDate {
            schedule.dueDate = last.dueDate
            if schedule.rule.mode == .afterCompletion || schedule.rule.mode == .once {
                schedule.anchorDate = last.dueDate
            }
        }
        schedule.isCompleted = false
        schedule.completedAt = nil
        schedule.lastCompletedAt = history.dropFirst().first(where: { !$0.wasSkipped })?.completedAt
        item.schedule = schedule
        RewardBook.revoke(completionID: last.id, in: context)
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

    static func setChecklist(_ entries: [ChecklistEntry], of item: CountdownItem, in context: ModelContext) {
        item.checklistRaw = Checklist.encode(entries)
        item.touch()
        save(context)
    }

    static func togglePin(_ item: CountdownItem, in context: ModelContext) {
        item.isPinned.toggle()
        item.touch()
        save(context)
    }

    // MARK: Löschen und Kopieren

    /// Löscht einen Eintrag. Bei verknüpften Einträgen entscheidet `alsoInCalendar`, ob auch das
    /// Gegenstück in Kalender bzw. Erinnerungen verschwindet. `keepsCopy`: Er steht noch unter „Zuletzt gelöscht“.
    static func delete(_ item: CountdownItem, alsoInCalendar: Bool = false, keepsCopy: Bool = true, in context: ModelContext) {
        let id = item.id
        if keepsCopy { TrashBin.keep(item, in: context) }
        if let key = item.sourceIdentifier, MirrorKey.kind(of: key) != nil {
            MirrorService.shared.entryDeleted(key: key, alsoRemote: alsoInCalendar)
        }
        FreshItems.shared.remove(id)
        context.delete(item)
        save(context)
        Task { await PendingActionQueue.removeScheduledReminders(for: id) }
    }

    /// Stellt einen gelöschten Eintrag wieder her („Rückgängig“ nach dem Löschen, „Zuletzt gelöscht“).
    static func reinsert(_ record: ItemRecord, in context: ModelContext) {
        TrashBin.remove(id: record.id, in: context)
        let hasCounterpart = record.sourceIdentifier.map { MirrorService.shared.entryRestored(key: $0) } ?? true
        let item = CountdownItem(title: record.title, schedule: record.schedule)
        context.insert(item)
        item.apply(record)
        if !hasCounterpart { item.sourceIdentifier = nil }
        if let categoryID = record.categoryID {
            let descriptor = FetchDescriptor<ItemCategory>(predicate: #Predicate { $0.id == categoryID })
            item.category = try? context.fetch(descriptor).first
        }
        for entry in record.completions {
            let completion = CompletionRecord(
                completedAt: entry.completedAt, dueDate: entry.dueDate, wasSkipped: entry.wasSkipped,
                note: entry.note, hadDueDate: entry.hadDueDate
            )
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
            title: L("\(item.title) (Kopie)", "\(item.title) (copy)"),
            schedule: schedule,
            notes: item.notes,
            symbolName: item.symbolName,
            colorHex: item.colorHex,
            reminderOffsets: item.reminderOffsets
        )
        copy.details = item.details
        copy.checklistRaw = Checklist.reset(item.checklistRaw)
        context.insert(copy)
        copy.category = item.category
        FreshItems.shared.add(copy.id)
        save(context)
        return copy
    }

    // MARK: Widgets

    /// Übernimmt Aktionen aus Widgets und Kurzbefehlen.
    @discardableResult
    static func applyPendingActions(in context: ModelContext) -> Int {
        let actions = SharedStore.takePendingActions()
        guard !actions.isEmpty else { return 0 }
        var applied = 0
        for action in actions.sorted(by: { $0.date < $1.date }) {
            guard let item = item(with: action.itemID, in: context) else { continue }
            switch action.kind {
            case .complete:
                if complete(item, at: action.date, in: context) != nil { applied += 1 }
            case .skip:
                if skip(item, in: context) != nil { applied += 1 }
            }
        }
        return applied
    }

    static func item(with id: UUID, in context: ModelContext) -> CountdownItem? {
        var descriptor = FetchDescriptor<CountdownItem>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            print("Speichern fehlgeschlagen: \(error)")
        }
        DataCoordinator.shared.dataChanged()
    }
}

/// Findet zu einem genannten Listennamen („#Haushalt“) die passende Liste.
enum CategoryMatcher {
    static func match(_ name: String?, in categories: [ItemCategory]) -> ItemCategory? {
        guard let name, !name.isEmpty else { return nil }
        func plain(_ text: String) -> String {
            text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let wanted = plain(name)
        return categories.first { plain($0.name) == wanted } ?? categories.first { plain($0.name).hasPrefix(wanted) }
    }
}

/// Punktekonto des Belohnungssystems. Bucht nur, solange der Modus eingeschaltet ist.
@MainActor
enum RewardBook {
    static func credit(item: CountdownItem, record: CompletionRecord, daysLate: Int, in context: ModelContext) {
        guard AppSettings.hannahActive else { return }
        let rules = AppSettings.rewardRules
        let amount = RewardEngine.points(rules: rules, itemPoints: item.points, daysLate: daysLate)
        if amount > 0 {
            context.insert(PointEntry(date: record.completedAt, amount: amount, title: item.title, kind: .task, referenceID: record.id))
        }
        let earlier = ((try? context.fetch(FetchDescriptor<CompletionRecord>())) ?? [])
            .filter { !$0.wasSkipped && $0.id != record.id }
            .map(\.completedAt)
        if RewardEngine.earnsStreakBonus(
            rules: rules, earlierCompletions: earlier, completedAt: record.completedAt, calendar: AppFormat.calendar
        ) {
            let title = L("\(rules.streakLength) Tage in Folge", "\(rules.streakLength) days in a row")
            context.insert(PointEntry(date: record.completedAt, amount: rules.streakBonus, title: title, kind: .streak, referenceID: record.id))
        }
    }

    /// Nimmt die Punkte einer rückgängig gemachten Erledigung zurück.
    static func revoke(completionID: UUID, in context: ModelContext) {
        let entries = (try? context.fetch(FetchDescriptor<PointEntry>())) ?? []
        for entry in entries where entry.referenceID == completionID && entry.kindRaw != PointRecord.Kind.redemption.rawValue {
            context.delete(entry)
        }
    }

    static func redeem(_ reward: RewardItem, in context: ModelContext) {
        context.insert(PointEntry(date: .now, amount: -reward.cost, title: reward.name, kind: .redemption, referenceID: reward.id))
        ItemActions.save(context)
    }
}

/// Wartung nach Synchronisation und Wiederherstellung.
@MainActor
enum Maintenance {
    /// Führt doppelte Listen (gleicher Name) und doppelte Einträge zusammen, ersetzt Symbole, die es nicht mehr gibt,
    /// und leert, was lange genug unter „Zuletzt gelöscht“ stand.
    /// Das kann passieren, wenn auf zwei Geräten vor dem ersten Sync Daten angelegt werden oder
    /// beide denselben Kalender abgleichen.
    static func removeDuplicates(in context: ModelContext) {
        var changed = false

        if let categories = try? context.fetch(FetchDescriptor<ItemCategory>(sortBy: [SortDescriptor(\.createdAt)])) {
            var keep: [String: ItemCategory] = [:]
            for category in categories {
                let symbol = SymbolCatalog.current(category.symbolName)
                if symbol != category.symbolName {
                    category.symbolName = symbol
                    changed = true
                }
                let key = category.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if let existing = keep[key] {
                    for item in category.items ?? [] { item.category = existing }
                    MirrorService.shared.categoryMerged(from: category.id, into: existing.id)
                    context.delete(category)
                    changed = true
                } else {
                    keep[key] = category
                }
            }
        }

        if let items = try? context.fetch(FetchDescriptor<CountdownItem>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])) {
            var seen = Set<UUID>()
            var seenSources = Set<String>()
            for item in items {
                let symbol = SymbolCatalog.current(item.symbolName)
                if symbol != item.symbolName {
                    item.symbolName = symbol
                    changed = true
                }
                let source = MirrorKey.kind(of: item.sourceIdentifier) == nil ? nil : item.sourceIdentifier
                if seen.contains(item.id) || source.map(seenSources.contains) == true {
                    context.delete(item)
                    changed = true
                } else {
                    seen.insert(item.id)
                    if let source { seenSources.insert(source) }
                }
            }
        }

        if TrashBin.cleanUp(in: context) { changed = true }
        if changed { ItemActions.save(context) }
    }
}
