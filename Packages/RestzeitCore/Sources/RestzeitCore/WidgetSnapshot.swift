import Foundation

/// Datenstand, den die App für Widgets (und Kurzbefehle) in den gemeinsamen
/// App-Group-Container schreibt. Widgets lesen nur diese JSON-Datei und greifen nicht
/// auf die Datenbank zu – das hält sie schnell, sparsam und unabhängig von iCloud.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public static let currentVersion = 1

    public var version: Int
    public var generatedAt: Date
    public var countdownStyle: CountdownStyle
    public var items: [WidgetItem]
    public var categories: [WidgetCategory]

    public init(generatedAt: Date, countdownStyle: CountdownStyle, items: [WidgetItem], categories: [WidgetCategory]) {
        self.version = Self.currentVersion
        self.generatedAt = generatedAt
        self.countdownStyle = countdownStyle
        self.items = items
        self.categories = categories
    }

    public static let empty = WidgetSnapshot(generatedAt: .distantPast, countdownStyle: .days, items: [], categories: [])

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> WidgetSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        return try decoder.decode(WidgetSnapshot.self, from: data)
    }
}

public struct WidgetItem: Codable, Sendable, Identifiable, Hashable {
    public var id: UUID
    public var title: String
    public var symbolName: String
    public var colorHex: String
    public var categoryID: UUID?
    public var isPinned: Bool
    public var schedule: ItemSchedule

    public init(id: UUID, title: String, symbolName: String, colorHex: String, categoryID: UUID?, isPinned: Bool, schedule: ItemSchedule) {
        self.id = id
        self.title = title
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.categoryID = categoryID
        self.isPinned = isPinned
        self.schedule = schedule
    }
}

public struct WidgetCategory: Codable, Sendable, Identifiable, Hashable {
    public var id: UUID
    public var name: String
    public var colorHex: String
    public var symbolName: String

    public init(id: UUID, name: String, colorHex: String, symbolName: String) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.symbolName = symbolName
    }
}

/// Aktion, die in einem Widget ausgelöst wurde und von der App übernommen wird.
public struct PendingAction: Codable, Sendable, Identifiable, Equatable {
    public enum Kind: String, Codable, Sendable {
        case complete
        case skip
    }

    public var id: UUID
    public var itemID: UUID
    public var kind: Kind
    public var date: Date

    public init(id: UUID = UUID(), itemID: UUID, kind: Kind, date: Date) {
        self.id = id
        self.itemID = itemID
        self.kind = kind
        self.date = date
    }

    public static func encode(_ actions: [PendingAction]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        return try encoder.encode(actions)
    }

    public static func decode(_ data: Data) -> [PendingAction] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        return (try? decoder.decode([PendingAction].self, from: data)) ?? []
    }
}

public extension ItemSchedule {
    /// Wendet eine Widget-Aktion an (gleiche Logik wie in der App).
    func applying(_ action: PendingAction, calendar: Calendar) -> ItemSchedule {
        switch action.kind {
        case .complete:
            guard kind == .task, !isCompleted else { return self }
            return completing(at: action.date, calendar: calendar).updated
        case .skip:
            return skipping(calendar: calendar) ?? self
        }
    }
}

public enum WidgetKindFilter: String, Codable, Sendable, CaseIterable {
    case all, tasks, events
}

public extension WidgetSnapshot {
    /// Schnappschuss mit noch nicht von der App verarbeiteten Widget-Aktionen.
    func applying(_ actions: [PendingAction], calendar: Calendar) -> WidgetSnapshot {
        guard !actions.isEmpty else { return self }
        var copy = self
        for action in actions.sorted(by: { $0.date < $1.date }) {
            if let index = copy.items.firstIndex(where: { $0.id == action.itemID }) {
                copy.items[index].schedule = copy.items[index].schedule.applying(action, calendar: calendar)
            }
        }
        return copy
    }

    /// Aktive Einträge, sortiert nach Dringlichkeit (Überfälliges zuerst, dann nach Termin).
    func upcoming(
        now: Date,
        calendar: Calendar,
        categoryID: UUID? = nil,
        filter: WidgetKindFilter = .all
    ) -> [WidgetItem] {
        items
            .filter { item in
                guard item.schedule.isActive(now: now, calendar: calendar) else { return false }
                if let categoryID, item.categoryID != categoryID { return false }
                switch filter {
                case .all: return true
                case .tasks: return item.schedule.kind == .task
                case .events: return item.schedule.kind == .event
                }
            }
            .sorted { lhs, rhs in
                let left = lhs.schedule.effectiveDueDate(now: now, calendar: calendar)
                let right = rhs.schedule.effectiveDueDate(now: now, calendar: calendar)
                return left == right ? lhs.title < rhs.title : left < right
            }
    }

    /// Eintrag für das Einzel-Widget ohne Auswahl: zuerst angeheftete, sonst der nächste Termin.
    func defaultItem(now: Date, calendar: Calendar) -> WidgetItem? {
        let active = upcoming(now: now, calendar: calendar)
        return active.first(where: { $0.isPinned }) ?? active.first
    }

    func category(for id: UUID?) -> WidgetCategory? {
        guard let id else { return nil }
        return categories.first { $0.id == id }
    }
}

/// Zeitpunkte, zu denen sich Widget-Inhalte ändern (Mitternacht, Termine mit Uhrzeit).
public enum WidgetTimelinePlanner {
    public static func refreshDates(for items: [WidgetItem], now: Date, calendar: Calendar, days: Int = 3) -> [Date] {
        var dates: Set<Date> = [now]
        var dayStart = calendar.startOfDay(for: now)
        for _ in 0..<days {
            guard let next = calendar.date(byAdding: .day, value: 1, to: dayStart) else { break }
            dates.insert(next.addingTimeInterval(1))
            dayStart = next
        }
        let horizon = calendar.date(byAdding: .day, value: days, to: now) ?? now
        for item in items where !item.schedule.isAllDay {
            let due = item.schedule.effectiveDueDate(now: now, calendar: calendar)
            if due > now && due < horizon { dates.insert(due.addingTimeInterval(1)) }
        }
        return dates.sorted()
    }
}
