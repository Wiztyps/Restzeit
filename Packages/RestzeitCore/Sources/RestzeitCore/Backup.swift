import Foundation

// MARK: - Sicherungsformat

/// Vollständige Datensicherung im JSON-Format.
///
/// Das Format ist versioniert und tolerant: Fehlende Felder erhalten Standardwerte,
/// damit Sicherungen älterer App-Versionen immer wiederhergestellt werden können.
public struct BackupArchive: Codable, Sendable, Equatable {
    /// 1: App 1.0 · 2: ohne Termin, zusätzliche Felder, Bereiche, Belohnungen (App 1.1)
    public static let currentFormatVersion = 2

    public var formatVersion: Int
    public var exportedAt: Date
    public var appVersion: String
    public var categories: [CategoryRecord]
    public var items: [ItemRecord]
    public var rewards: [RewardRecord]
    public var points: [PointRecord]

    public init(
        exportedAt: Date, appVersion: String, categories: [CategoryRecord], items: [ItemRecord],
        rewards: [RewardRecord] = [], points: [PointRecord] = []
    ) {
        self.formatVersion = Self.currentFormatVersion
        self.exportedAt = exportedAt
        self.appVersion = appVersion
        self.categories = categories
        self.items = items
        self.rewards = rewards
        self.points = points
    }

    enum CodingKeys: String, CodingKey {
        case formatVersion, exportedAt, appVersion, categories, items, rewards, points
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = try c.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1
        exportedAt = try c.decodeIfPresent(Date.self, forKey: .exportedAt) ?? Date(timeIntervalSince1970: 0)
        appVersion = try c.decodeIfPresent(String.self, forKey: .appVersion) ?? "?"
        categories = try c.decodeIfPresent([CategoryRecord].self, forKey: .categories) ?? []
        items = try c.decodeIfPresent([ItemRecord].self, forKey: .items) ?? []
        rewards = try c.decodeIfPresent([RewardRecord].self, forKey: .rewards) ?? []
        points = try c.decodeIfPresent([PointRecord].self, forKey: .points) ?? []
    }

    public var completionCount: Int {
        items.reduce(0) { $0 + $1.completions.count }
    }

    // MARK: JSON

    public func encoded() throws -> Data {
        try BackupCoding.makeEncoder().encode(self)
    }

    public static func decode(from data: Data) throws -> BackupArchive {
        do {
            let archive = try BackupCoding.makeDecoder().decode(BackupArchive.self, from: data)
            guard archive.formatVersion <= currentFormatVersion else {
                throw BackupError.newerFormat(archive.formatVersion)
            }
            return archive
        } catch let error as BackupError {
            throw error
        } catch {
            throw BackupError.unreadable(String(describing: error))
        }
    }

    /// Dateiname wie „Taskpilot-Sicherung-2026-12-03-1830.json“.
    public static func fileName(for date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return String(
            format: AppName.current + "-Sicherung-%04d-%02d-%02d-%02d%02d.json",
            c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0
        )
    }
}

public enum BackupError: Error, Equatable, LocalizedError {
    case unreadable(String)
    case newerFormat(Int)

    public var errorDescription: String? {
        switch self {
        case .unreadable:
            return L("Die Datei ist keine gültige Sicherung dieser App.", "This file is not a valid backup of this app.")
        case .newerFormat(let version):
            return L("Die Sicherung stammt aus einer neueren App-Version (Format \(version)). Bitte aktualisiere die App.",
                     "This backup was made by a newer version of the app (format \(version)). Please update the app.")
        }
    }
}

enum BackupCoding {
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(string(from: date))
        }
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            if let seconds = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: seconds)
            }
            let text = try container.decode(String.self)
            if let date = date(from: text) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Ungültiges Datum: \(text)")
        }
        return decoder
    }

    static func string(from date: Date) -> String {
        date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }

    static func date(from text: String) -> Date? {
        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text) { return date }
        return try? Date.ISO8601FormatStyle().parse(text)
    }
}

// MARK: - Datensätze

public struct CategoryRecord: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var colorHex: String
    public var symbolName: String
    public var sortOrder: Int
    /// Bereich: „personal“, „work“ oder „both“ (leer = Privat).
    public var space: String

    public init(id: UUID, name: String, colorHex: String, symbolName: String, sortOrder: Int, space: String = "") {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.symbolName = symbolName
        self.sortOrder = sortOrder
        self.space = space
    }

    enum CodingKeys: String, CodingKey { case id, name, colorHex, symbolName, sortOrder, space }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Kategorie"
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "#5E5CE6"
        symbolName = try c.decodeIfPresent(String.self, forKey: .symbolName) ?? "folder"
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        space = try c.decodeIfPresent(String.self, forKey: .space) ?? ""
    }
}

public struct CompletionEntry: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var completedAt: Date
    public var dueDate: Date
    public var wasSkipped: Bool
    public var note: String?
    /// `false`: Die Aufgabe hatte keinen Termin und zählt nicht zur Pünktlichkeit.
    public var hadDueDate: Bool

    public init(id: UUID, completedAt: Date, dueDate: Date, wasSkipped: Bool, note: String?, hadDueDate: Bool = true) {
        self.id = id
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.wasSkipped = wasSkipped
        self.note = note
        self.hadDueDate = hadDueDate
    }

    enum CodingKeys: String, CodingKey { case id, completedAt, dueDate, wasSkipped, note, hadDueDate }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        completedAt = try c.decode(Date.self, forKey: .completedAt)
        dueDate = try c.decodeIfPresent(Date.self, forKey: .dueDate) ?? completedAt
        wasSkipped = try c.decodeIfPresent(Bool.self, forKey: .wasSkipped) ?? false
        note = try c.decodeIfPresent(String.self, forKey: .note)
        hadDueDate = try c.decodeIfPresent(Bool.self, forKey: .hadDueDate) ?? true
    }
}

public struct ItemRecord: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var title: String
    public var notes: String
    public var kind: ItemKind
    public var dueDate: Date
    public var isAllDay: Bool
    public var repeatMode: RepeatMode
    public var repeatInterval: Int
    public var repeatUnit: IntervalUnit
    public var anchorDate: Date
    public var isCompleted: Bool
    public var completedAt: Date?
    public var lastCompletedAt: Date?
    public var isPinned: Bool
    public var symbolName: String
    public var colorHex: String?
    public var reminderOffsets: [Int]
    public var categoryID: UUID?
    public var createdAt: Date
    public var updatedAt: Date
    public var sourceIdentifier: String?
    public var sourceName: String?
    public var completions: [CompletionEntry]
    public var hasDueDate: Bool
    public var details: EntryDetails

    public init(
        id: UUID, title: String, notes: String, schedule: ItemSchedule, isPinned: Bool,
        symbolName: String, colorHex: String?, reminderOffsets: [Int], categoryID: UUID?,
        updatedAt: Date, sourceIdentifier: String?, sourceName: String?, completions: [CompletionEntry],
        details: EntryDetails = EntryDetails()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.kind = schedule.kind
        self.dueDate = schedule.dueDate
        self.isAllDay = schedule.isAllDay
        self.repeatMode = schedule.rule.mode
        self.repeatInterval = schedule.rule.interval
        self.repeatUnit = schedule.rule.unit
        self.anchorDate = schedule.anchorDate
        self.isCompleted = schedule.isCompleted
        self.completedAt = schedule.completedAt
        self.lastCompletedAt = schedule.lastCompletedAt
        self.isPinned = isPinned
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.reminderOffsets = reminderOffsets
        self.categoryID = categoryID
        self.createdAt = schedule.createdAt
        self.updatedAt = updatedAt
        self.sourceIdentifier = sourceIdentifier
        self.sourceName = sourceName
        self.completions = completions
        self.hasDueDate = schedule.hasDueDate
        self.details = details
    }

    public var schedule: ItemSchedule {
        ItemSchedule(
            kind: kind,
            dueDate: dueDate,
            isAllDay: isAllDay,
            rule: RepeatRule(mode: repeatMode, interval: repeatInterval, unit: repeatUnit),
            anchorDate: anchorDate,
            isCompleted: isCompleted,
            completedAt: completedAt,
            lastCompletedAt: lastCompletedAt,
            createdAt: createdAt,
            hasDueDate: hasDueDate
        )
    }

    enum CodingKeys: String, CodingKey {
        case id, title, notes, kind, dueDate, isAllDay, repeatMode, repeatInterval, repeatUnit, anchorDate
        case isCompleted, completedAt, lastCompletedAt, isPinned, symbolName, colorHex, reminderOffsets
        case categoryID, createdAt, updatedAt, sourceIdentifier, sourceName, completions, hasDueDate, details
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? L("Ohne Titel", "Untitled")
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        kind = ItemKind(rawValue: try c.decodeIfPresent(String.self, forKey: .kind) ?? "") ?? .task
        dueDate = try c.decode(Date.self, forKey: .dueDate)
        isAllDay = try c.decodeIfPresent(Bool.self, forKey: .isAllDay) ?? true
        repeatMode = RepeatMode(rawValue: try c.decodeIfPresent(String.self, forKey: .repeatMode) ?? "") ?? .once
        repeatInterval = max(1, try c.decodeIfPresent(Int.self, forKey: .repeatInterval) ?? 1)
        repeatUnit = IntervalUnit(rawValue: try c.decodeIfPresent(String.self, forKey: .repeatUnit) ?? "") ?? .month
        anchorDate = try c.decodeIfPresent(Date.self, forKey: .anchorDate) ?? dueDate
        isCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
        lastCompletedAt = try c.decodeIfPresent(Date.self, forKey: .lastCompletedAt)
        isPinned = try c.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        symbolName = try c.decodeIfPresent(String.self, forKey: .symbolName) ?? "calendar"
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex)
        reminderOffsets = try c.decodeIfPresent([Int].self, forKey: .reminderOffsets) ?? []
        categoryID = try c.decodeIfPresent(UUID.self, forKey: .categoryID)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? dueDate
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
        sourceIdentifier = try c.decodeIfPresent(String.self, forKey: .sourceIdentifier)
        sourceName = try c.decodeIfPresent(String.self, forKey: .sourceName)
        completions = try c.decodeIfPresent([CompletionEntry].self, forKey: .completions) ?? []
        hasDueDate = try c.decodeIfPresent(Bool.self, forKey: .hasDueDate) ?? true
        details = try c.decodeIfPresent(EntryDetails.self, forKey: .details) ?? EntryDetails()
    }
}

// MARK: - Wiederherstellung planen

public enum RestoreMode: String, Sendable, CaseIterable, Identifiable {
    /// Neue Einträge ergänzen, vorhandene nur aktualisieren, wenn die Sicherung neuer ist.
    case merge
    /// Alle vorhandenen Daten löschen und durch die Sicherung ersetzen.
    case replace

    public var id: String { rawValue }
}

public struct RestorePlan: Sendable, Equatable {
    public var deletesExistingData: Bool
    public var categoriesToInsert: [CategoryRecord]
    public var itemsToInsert: [ItemRecord]
    public var itemsToUpdate: [ItemRecord]
    public var unchangedItemCount: Int

    public var summary: String {
        var parts: [String] = []
        if deletesExistingData { parts.append(L("Vorhandene Daten werden ersetzt", "Existing data will be replaced")) }
        parts.append(L("\(itemsToInsert.count) neu", "\(itemsToInsert.count) new"))
        if !itemsToUpdate.isEmpty { parts.append(L("\(itemsToUpdate.count) aktualisiert", "\(itemsToUpdate.count) updated")) }
        if unchangedItemCount > 0 { parts.append(L("\(unchangedItemCount) unverändert", "\(unchangedItemCount) unchanged")) }
        if !categoriesToInsert.isEmpty { parts.append(L("\(categoriesToInsert.count) Listen neu", "\(categoriesToInsert.count) new lists")) }
        return parts.joined(separator: " · ")
    }
}

public enum RestorePlanner {
    /// - Parameters:
    ///   - existingItems: vorhandene Einträge (ID → letzte Änderung)
    ///   - existingCategoryIDs: vorhandene Kategorien
    public static func plan(
        archive: BackupArchive,
        existingItems: [UUID: Date],
        existingCategoryIDs: Set<UUID>,
        mode: RestoreMode
    ) -> RestorePlan {
        switch mode {
        case .replace:
            return RestorePlan(
                deletesExistingData: true,
                categoriesToInsert: archive.categories,
                itemsToInsert: archive.items,
                itemsToUpdate: [],
                unchangedItemCount: 0
            )
        case .merge:
            var inserts: [ItemRecord] = []
            var updates: [ItemRecord] = []
            var unchanged = 0
            for item in archive.items {
                if let existingDate = existingItems[item.id] {
                    if item.updatedAt > existingDate { updates.append(item) } else { unchanged += 1 }
                } else {
                    inserts.append(item)
                }
            }
            let newCategories = archive.categories.filter { !existingCategoryIDs.contains($0.id) }
            return RestorePlan(
                deletesExistingData: false,
                categoriesToInsert: newCategories,
                itemsToInsert: inserts,
                itemsToUpdate: updates,
                unchangedItemCount: unchanged
            )
        }
    }

    /// Welche Sicherungsdateien beim automatischen Aufräumen gelöscht werden (älteste zuerst).
    public static func filesToPrune(_ fileNames: [String], keep: Int) -> [String] {
        let backups = fileNames
            .compactMap { name -> (stamp: String, name: String)? in
                guard name.hasSuffix(".json"), let mark = name.range(of: "-Sicherung-"),
                      AppName.all.contains(String(name[..<mark.lowerBound])) else { return nil }
                return (String(name[mark.upperBound...]), name)
            }
            .sorted { $0.stamp < $1.stamp }
        guard backups.count > keep else { return [] }
        return backups.prefix(backups.count - keep).map(\.name)
    }
}

// MARK: - CSV-Export

/// Export als CSV (Semikolon-getrennt, UTF-8 mit BOM) – öffnet sich direkt in Excel/Numbers.
public enum CSVExporter {
    public static func csv(
        items: [ItemRecord],
        categoryNames: [UUID: String],
        now: Date,
        calendar: Calendar
    ) -> String {
        let dates = DateText(calendar: calendar, locale: Locale(identifier: "de_DE"))
        var rows: [[String]] = [[
            L("Titel", "Title"), L("Art", "Type"), L("Termin", "Date"), L("Uhrzeit", "Time"), L("Wiederholung", "Repeat"),
            L("Liste", "List"), "Status", L("Verbleibend", "Time left"), L("Erledigt am", "Completed on"),
            L("Anzahl Erledigungen", "Completions"), L("Priorität", "Priority"), L("Ort", "Location"), "Link",
            L("Kontakt", "Contact"), L("Notizen", "Notes")
        ]]
        for item in items {
            let schedule = item.schedule
            let due = schedule.effectiveDueDate(now: now, calendar: calendar)
            rows.append([
                item.title,
                AppText.kindName(item.kind),
                schedule.hasDueDate ? dates.numeric(due) : "",
                item.isAllDay || !schedule.hasDueDate ? "" : dates.numericTime(due),
                AppText.ruleDescription(schedule.rule),
                item.categoryID.flatMap { categoryNames[$0] } ?? "",
                statusText(schedule.state(now: now, calendar: calendar), kind: item.kind),
                Countdown.phrase(for: schedule, now: now, calendar: calendar),
                item.completedAt.map { dates.numeric($0) } ?? "",
                String(item.completions.filter { !$0.wasSkipped }.count),
                item.details.priority == .none ? "" : AppText.priorityName(item.details.priority),
                item.details.location,
                item.details.link,
                item.details.contact,
                item.notes
            ])
        }
        return "\u{FEFF}" + rows.map { $0.map(escape).joined(separator: ";") }.joined(separator: "\r\n") + "\r\n"
    }

    public static func statusText(_ state: DueState, kind: ItemKind) -> String {
        switch state {
        case .completed: return kind == .task ? L("Erledigt", "Done") : L("Archiviert", "Archived")
        case .overdue: return L("Überfällig", "Overdue")
        case .past: return L("Vergangen", "Past")
        case .today: return L("Heute", "Today")
        case .upcoming: return L("Anstehend", "Upcoming")
        case .unscheduled: return AppText.noDate
        }
    }

    static func escape(_ field: String) -> String {
        if field.contains(";") || field.contains("\"") || field.contains("\n") || field.contains("\r") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }
}
