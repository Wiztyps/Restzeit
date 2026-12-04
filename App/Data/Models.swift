import Foundation
import RestzeitCore
import SwiftData

// Hinweise zur Modellierung (wichtig für iCloud/CloudKit):
// - Alle Eigenschaften haben Standardwerte oder sind optional.
// - Keine eindeutigen Constraints (@Attribute(.unique) wird von CloudKit nicht unterstützt).
// - Beziehungen sind optional und haben eine Gegenrichtung.
// - Aufzählungen werden als Text gespeichert (stabil, filterbar, zukunftssicher).

@Model
final class CountdownItem {
    var id: UUID = UUID()
    var title: String = ""
    var notes: String = ""
    var kindRaw: String = "task"
    var dueDate: Date = Date.now
    var isAllDay: Bool = true
    var repeatModeRaw: String = "once"
    var repeatInterval: Int = 1
    var repeatUnitRaw: String = "month"
    var anchorDate: Date = Date.now
    var isCompleted: Bool = false
    var completedAt: Date?
    var lastCompletedAt: Date?
    var isPinned: Bool = false
    var symbolName: String = "calendar"
    var colorHex: String?
    var reminderOffsets: [Int] = []
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    /// Herkunft beim Import (verhindert doppelte Importe).
    var sourceIdentifier: String?
    var sourceName: String?

    var category: ItemCategory?

    @Relationship(deleteRule: .cascade, inverse: \CompletionRecord.item)
    var completions: [CompletionRecord]? = []

    init(
        title: String,
        schedule: ItemSchedule,
        notes: String = "",
        symbolName: String = "calendar",
        colorHex: String? = nil,
        reminderOffsets: [Int] = [],
        isPinned: Bool = false
    ) {
        self.id = UUID()
        self.title = title
        self.notes = notes
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.reminderOffsets = reminderOffsets
        self.isPinned = isPinned
        self.kindRaw = schedule.kind.rawValue
        self.dueDate = schedule.dueDate
        self.isAllDay = schedule.isAllDay
        self.repeatModeRaw = schedule.rule.mode.rawValue
        self.repeatInterval = schedule.rule.interval
        self.repeatUnitRaw = schedule.rule.unit.rawValue
        self.anchorDate = schedule.anchorDate
        self.isCompleted = schedule.isCompleted
        self.completedAt = schedule.completedAt
        self.lastCompletedAt = schedule.lastCompletedAt
        self.createdAt = schedule.createdAt
        self.updatedAt = Date.now
    }
}

@Model
final class ItemCategory {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#5E5CE6"
    var symbolName: String = "folder.fill"
    var sortOrder: Int = 0
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .nullify, inverse: \CountdownItem.category)
    var items: [CountdownItem]? = []

    init(name: String, colorHex: String, symbolName: String, sortOrder: Int) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.symbolName = symbolName
        self.sortOrder = sortOrder
        self.createdAt = Date.now
    }
}

/// Eintrag im Verlauf: Erledigung oder übersprungener Termin.
@Model
final class CompletionRecord {
    var id: UUID = UUID()
    var completedAt: Date = Date.now
    /// Termin, der zum Zeitpunkt der Erledigung galt (für Pünktlichkeit und „Rückgängig“).
    var dueDate: Date = Date.now
    var wasSkipped: Bool = false
    var note: String?
    var item: CountdownItem?

    init(completedAt: Date, dueDate: Date, wasSkipped: Bool = false, note: String? = nil) {
        self.id = UUID()
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.wasSkipped = wasSkipped
        self.note = note
    }
}

// MARK: - Versioniertes Schema

/// Grundlage für spätere Datenmigrationen (wichtig, sobald die App veröffentlicht ist).
enum RestzeitSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [CountdownItem.self, ItemCategory.self, CompletionRecord.self]
    }
}

enum RestzeitMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [RestzeitSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

// MARK: - Abbildung auf die Kernlogik

extension CountdownItem {
    var kind: ItemKind {
        get { ItemKind(rawValue: kindRaw) ?? .task }
        set { kindRaw = newValue.rawValue }
    }

    var rule: RepeatRule {
        get {
            RepeatRule(
                mode: RepeatMode(rawValue: repeatModeRaw) ?? .once,
                interval: repeatInterval,
                unit: IntervalUnit(rawValue: repeatUnitRaw) ?? .month
            )
        }
        set {
            repeatModeRaw = newValue.mode.rawValue
            repeatInterval = newValue.interval
            repeatUnitRaw = newValue.unit.rawValue
        }
    }

    var schedule: ItemSchedule {
        get {
            ItemSchedule(
                kind: kind,
                dueDate: dueDate,
                isAllDay: isAllDay,
                rule: rule,
                anchorDate: anchorDate,
                isCompleted: isCompleted,
                completedAt: completedAt,
                lastCompletedAt: lastCompletedAt,
                createdAt: createdAt
            )
        }
        set {
            kind = newValue.kind
            dueDate = newValue.dueDate
            isAllDay = newValue.isAllDay
            rule = newValue.rule
            anchorDate = newValue.anchorDate
            isCompleted = newValue.isCompleted
            completedAt = newValue.completedAt
            lastCompletedAt = newValue.lastCompletedAt
        }
    }

    /// Eigene Farbe, sonst Kategoriefarbe, sonst Markenfarbe.
    var displayColorHex: String {
        colorHex ?? category?.colorHex ?? ColorPalette.brandHex
    }

    /// Verlauf, neueste zuerst.
    var history: [CompletionRecord] {
        (completions ?? []).sorted { $0.completedAt > $1.completedAt }
    }

    func touch() {
        updatedAt = Date.now
    }

    func effectiveDueDate(now: Date = .now) -> Date {
        schedule.effectiveDueDate(now: now, calendar: AppFormat.calendar)
    }

    func state(now: Date = .now) -> DueState {
        schedule.state(now: now, calendar: AppFormat.calendar)
    }
}

// MARK: - Sicherung

extension CountdownItem {
    var record: ItemRecord {
        ItemRecord(
            id: id,
            title: title,
            notes: notes,
            schedule: schedule,
            isPinned: isPinned,
            symbolName: symbolName,
            colorHex: colorHex,
            reminderOffsets: reminderOffsets,
            categoryID: category?.id,
            updatedAt: updatedAt,
            sourceIdentifier: sourceIdentifier,
            sourceName: sourceName,
            completions: history.map {
                CompletionEntry(id: $0.id, completedAt: $0.completedAt, dueDate: $0.dueDate, wasSkipped: $0.wasSkipped, note: $0.note)
            }
        )
    }

    /// Übernimmt alle Felder aus einer Sicherung (ohne Kategorie und Verlauf).
    func apply(_ record: ItemRecord) {
        id = record.id
        title = record.title
        notes = record.notes
        schedule = record.schedule
        createdAt = record.createdAt
        isPinned = record.isPinned
        symbolName = record.symbolName
        colorHex = record.colorHex
        reminderOffsets = record.reminderOffsets
        sourceIdentifier = record.sourceIdentifier
        sourceName = record.sourceName
        updatedAt = record.updatedAt
    }
}

extension ItemCategory {
    var record: CategoryRecord {
        CategoryRecord(id: id, name: name, colorHex: colorHex, symbolName: symbolName, sortOrder: sortOrder)
    }

    var activeItemCount: Int {
        (items ?? []).filter { $0.schedule.isActive(now: .now, calendar: AppFormat.calendar) }.count
    }
}
