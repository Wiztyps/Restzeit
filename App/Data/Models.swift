import Foundation
import RestzeitCore
import SwiftData

// Hinweise zur Modellierung (wichtig für iCloud/CloudKit):
// - Alle Eigenschaften haben Standardwerte oder sind optional.
// - Keine eindeutigen Constraints (@Attribute(.unique) wird von CloudKit nicht unterstützt).
// - Beziehungen sind optional und haben eine Gegenrichtung.
// - Aufzählungen werden als Text gespeichert (stabil, filterbar, zukunftssicher).
// - Neue Eigenschaften kommen nur dazu, nie weg: So kann iOS vorhandene Datenbanken ohne
//   Migrationsplan anpassen. Nach jeder Änderung hier muss das iCloud-Schema neu angelegt und
//   veröffentlicht werden (docs/Launch-Anleitung.md).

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

    // Ab Version 1.1
    /// `false`: Eintrag ohne Termin (`dueDate` ist dann ohne Bedeutung).
    var hasDueDate: Bool = true
    var location: String = ""
    var link: String = ""
    var contact: String = ""
    var priorityRaw: Int = 0
    /// Dauer in Minuten, 0 = keine Angabe.
    var durationMinutes: Int = 0
    /// Unterliste in der Speicherform von `Checklist`.
    var checklistRaw: String = ""
    /// Bereich (Privat/Arbeit), maßgeblich nur ohne Liste.
    var spaceRaw: String = ""
    /// Eigene Punktzahl im Belohnungssystem, 0 = Standard.
    var points: Int = 0
    /// Kalenderserie, deren Rhythmus Restzeit nicht ausdrücken kann: Der Termin kommt immer vom Kalender.
    var isComplexSeries: Bool = false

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
        self.hasDueDate = schedule.hasDueDate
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
    /// Bereich: „personal“, „work“ oder „both“ (leer = Privat). Ab Version 1.1.
    var spaceRaw: String = ""

    @Relationship(deleteRule: .nullify, inverse: \CountdownItem.category)
    var items: [CountdownItem]? = []

    init(name: String, colorHex: String, symbolName: String, sortOrder: Int, spaceRaw: String = "") {
        self.id = UUID()
        self.spaceRaw = spaceRaw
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
    /// `false`: Aufgabe hatte keinen Termin und zählt nicht zur Pünktlichkeit. Ab Version 1.1.
    var hadDueDate: Bool = true
    var item: CountdownItem?

    init(completedAt: Date, dueDate: Date, wasSkipped: Bool = false, note: String? = nil, hadDueDate: Bool = true) {
        self.hadDueDate = hadDueDate
        self.id = UUID()
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.wasSkipped = wasSkipped
        self.note = note
    }
}

/// Selbst angelegte Belohnung im Belohnungssystem. Ab Version 1.1.
@Model
final class RewardItem {
    var id: UUID = UUID()
    var name: String = ""
    var cost: Int = 100
    var symbolName: String = "gift.fill"
    var createdAt: Date = Date.now

    init(name: String, cost: Int, symbolName: String) {
        self.id = UUID()
        self.name = name
        self.cost = max(1, cost)
        self.symbolName = symbolName
        self.createdAt = Date.now
    }
}

/// Buchung auf dem Punktekonto. Ab Version 1.1.
@Model
final class PointEntry {
    var id: UUID = UUID()
    var date: Date = Date.now
    var amount: Int = 0
    var title: String = ""
    var kindRaw: String = "task"
    /// Erledigung bzw. Belohnung, zu der die Buchung gehört.
    var referenceID: UUID?

    init(date: Date, amount: Int, title: String, kind: PointRecord.Kind, referenceID: UUID?) {
        self.id = UUID()
        self.date = date
        self.amount = amount
        self.title = title
        self.kindRaw = kind.rawValue
        self.referenceID = referenceID
    }
}

/// Gelöschter Eintrag, 30 Tage lang zum Zurückholen (siehe `TrashBin`). Ab Version 1.1.
@Model
final class DeletedEntry {
    /// Kennung des Eintrags.
    var id: UUID = UUID()
    var title: String = ""
    var deletedAt: Date = Date.now
    /// Der ganze Eintrag samt Verlauf als JSON (`ItemRecord`).
    var recordData: Data = Data()

    init(id: UUID, title: String, recordData: Data) {
        self.id = id
        self.title = title
        self.deletedAt = Date.now
        self.recordData = recordData
    }
}

/// Alle gespeicherten Typen.
enum RestzeitModels {
    static let all: [any PersistentModel.Type] = [
        CountdownItem.self, ItemCategory.self, CompletionRecord.self, RewardItem.self, PointEntry.self, DeletedEntry.self
    ]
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
                createdAt: createdAt,
                hasDueDate: hasDueDate
            )
        }
        set {
            hasDueDate = newValue.hasDueDate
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

    /// Eigene Farbe, sonst die der Liste, sonst die Leitfarbe des Farbthemas.
    var displayColorHex: String {
        colorHex ?? category?.colorHex ?? ColorPalette.brandHex
    }

    var details: EntryDetails {
        get {
            EntryDetails(
                location: location, link: link, contact: contact,
                priority: ItemPriority(rawValue: priorityRaw) ?? .none,
                durationMinutes: durationMinutes, checklist: checklistRaw, space: spaceRaw, points: points
            )
        }
        set {
            location = newValue.location
            link = newValue.link
            contact = newValue.contact
            priorityRaw = newValue.priority.rawValue
            durationMinutes = newValue.durationMinutes
            checklistRaw = newValue.checklist
            spaceRaw = newValue.space
            points = newValue.points
        }
    }

    var priority: ItemPriority { ItemPriority(rawValue: priorityRaw) ?? .none }

    /// Zugehörigkeit zu Privat oder Arbeit: Die Liste bestimmt, ohne Liste der Eintrag selbst.
    var workspaceRaw: String { category?.spaceRaw ?? spaceRaw }

    /// Im Bereich Arbeit zählen auf Wunsch nur Arbeitstage: `region` nennt die Feiertage, `nil` heißt Kalendertage.
    func workdays(in region: HolidayRegion?) -> HolidayRegion? {
        region != nil && workspaceRaw == Workspace.work.rawValue ? region : nil
    }

    /// Verknüpft mit einem Eintrag in Kalender oder Erinnerungen.
    var isMirrored: Bool { MirrorKey.kind(of: sourceIdentifier) != nil }

    var overviewEntry: OverviewEntry {
        OverviewEntry(id: id, title: title, schedule: schedule, isPinned: isPinned, priority: priority)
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
                CompletionEntry(
                    id: $0.id, completedAt: $0.completedAt, dueDate: $0.dueDate,
                    wasSkipped: $0.wasSkipped, note: $0.note, hadDueDate: $0.hadDueDate
                )
            },
            details: details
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
        symbolName = SymbolCatalog.current(record.symbolName)
        colorHex = record.colorHex
        reminderOffsets = record.reminderOffsets
        sourceIdentifier = record.sourceIdentifier
        sourceName = record.sourceName
        details = record.details
        updatedAt = record.updatedAt
    }
}

extension ItemCategory {
    var record: CategoryRecord {
        CategoryRecord(id: id, name: name, colorHex: colorHex, symbolName: symbolName, sortOrder: sortOrder, space: spaceRaw)
    }

    var activeItemCount: Int {
        (items ?? []).filter { $0.schedule.isActive(now: .now, calendar: AppFormat.calendar) }.count
    }
}

extension RewardItem {
    var record: RewardRecord {
        RewardRecord(id: id, name: name, cost: cost, symbolName: symbolName, createdAt: createdAt)
    }
}

extension PointEntry {
    var record: PointRecord {
        PointRecord(
            id: id, date: date, amount: amount, title: title,
            kind: PointRecord.Kind(rawValue: kindRaw) ?? .task, referenceID: referenceID
        )
    }
}

/// Aufbau von `CountdownItem.sourceIdentifier`: Vorsilbe plus Kennung aus EventKit.
enum MirrorKey {
    static let event = "ek:"
    static let reminder = "ekr:"

    static func make(_ kind: MirrorKind, externalID: String) -> String {
        (kind == .event ? event : reminder) + externalID
    }

    static func kind(of key: String?) -> MirrorKind? {
        guard let key else { return nil }
        if key.hasPrefix(reminder) { return .reminder }
        return key.hasPrefix(event) ? .event : nil
    }

    static func externalID(of key: String) -> String {
        guard let separator = key.firstIndex(of: ":") else { return key }
        return String(key[key.index(after: separator)...])
    }
}
