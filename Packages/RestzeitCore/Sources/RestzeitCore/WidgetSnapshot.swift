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
    /// Darstellung der App (Kennung des Stils), damit Widgets dazu passen.
    public var styleID: String?
    /// In der Übersicht ausgeblendete Listen (`HiddenLists`). Fehlt in älteren Schnappschüssen.
    public var hiddenLists: String?

    public init(
        generatedAt: Date, countdownStyle: CountdownStyle, items: [WidgetItem], categories: [WidgetCategory],
        styleID: String? = nil, hiddenLists: String? = nil
    ) {
        self.version = Self.currentVersion
        self.generatedAt = generatedAt
        self.countdownStyle = countdownStyle
        self.items = items
        self.categories = categories
        self.styleID = styleID
        self.hiddenLists = hiddenLists
    }

    /// Was auch die Übersicht zeigt.
    public var visibleItems: [WidgetItem] {
        let hidden = HiddenLists(raw: hiddenLists ?? "")
        return hidden.isEmpty ? items : items.filter { !hidden.contains($0.categoryID) }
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
    /// Fehlt in älteren Schnappschüssen.
    public var priorityRaw: Int?
    /// Für Einträge, bei denen nur Arbeitstage zählen: die Kennung der Feiertage. Fehlt in älteren Schnappschüssen.
    public var workdaysRaw: String?

    public init(
        id: UUID, title: String, symbolName: String, colorHex: String, categoryID: UUID?, isPinned: Bool, schedule: ItemSchedule,
        priority: ItemPriority = .none, workdays: HolidayRegion? = nil
    ) {
        self.id = id
        self.title = title
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.categoryID = categoryID
        self.isPinned = isPinned
        self.schedule = schedule
        priorityRaw = priority == .none ? nil : priority.rawValue
        workdaysRaw = workdays?.rawValue
    }

    public var priority: ItemPriority { priorityRaw.flatMap(ItemPriority.init(rawValue:)) ?? .none }

    public var workdays: HolidayRegion? { workdaysRaw.flatMap(HolidayRegion.init(rawValue:)) }

    public var overviewEntry: OverviewEntry {
        OverviewEntry(id: id, title: title, schedule: schedule, isPinned: isPinned, priority: priority)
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
    /// Schnappschuss mit geteilten oder eingesprochenen Einträgen, die die App noch nicht übernommen hat.
    /// `fallbackColorHex` gilt für Einträge ohne Liste.
    func adding(_ inbox: [InboxEntry], fallbackColorHex: String = "#5F6875") -> WidgetSnapshot {
        guard !inbox.isEmpty else { return self }
        var copy = self
        let known = Set(copy.items.map(\.id))
        for entry in inbox where !known.contains(entry.id) {
            let category = categories.first { $0.id == entry.categoryID }
            copy.items.append(WidgetItem(
                id: entry.id,
                title: entry.parsed.title,
                symbolName: SymbolGuesser.symbol(for: entry.parsed.title, kind: entry.parsed.kind),
                colorHex: category?.colorHex ?? fallbackColorHex,
                categoryID: entry.categoryID,
                isPinned: false,
                schedule: entry.parsed.schedule(createdAt: entry.createdAt)
            ))
        }
        return copy
    }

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

    /// Aktive Einträge, sortiert nach Dringlichkeit (Überfälliges zuerst, dann nach Termin). Ausgeblendetes fehlt,
    /// außer das Widget zeigt genau diese Liste.
    func upcoming(
        now: Date,
        calendar: Calendar,
        categoryID: UUID? = nil,
        filter: WidgetKindFilter = .all
    ) -> [WidgetItem] {
        (categoryID == nil ? visibleItems : items)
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
        for item in items where !item.schedule.isAllDay && item.schedule.hasDueDate {
            let due = item.schedule.effectiveDueDate(now: now, calendar: calendar)
            if due > now && due < horizon { dates.insert(due.addingTimeInterval(1)) }
        }
        return dates.sorted()
    }
}

/// Eintrag aus der Teilen-Funktion oder einem Kurzbefehl, den die App beim nächsten Öffnen übernimmt.
public struct InboxEntry: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID
    public var createdAt: Date
    public var parsed: ParsedEntry
    public var categoryID: UUID?
    /// Bereich („personal“/„work“), wenn keine Liste gewählt ist.
    public var space: String

    public init(id: UUID = UUID(), createdAt: Date, parsed: ParsedEntry, categoryID: UUID? = nil, space: String = "") {
        self.id = id
        self.createdAt = createdAt
        self.parsed = parsed
        self.categoryID = categoryID
        self.space = space
    }

    public static func encode(_ entries: [InboxEntry]) throws -> Data { try JSONEncoder().encode(entries) }

    public static func decode(_ data: Data) -> [InboxEntry] {
        (try? JSONDecoder().decode([InboxEntry].self, from: data)) ?? []
    }
}

/// Abschnitte der Listen-Widgets. Gröber als in der App, damit jede Zeile dem Inhalt gehört.
/// Wie dort steht „Ohne Termin“ gleich nach „Heute“.
public enum WidgetGroupKind: String, CaseIterable, Sendable {
    case overdue, today, unscheduled, week, later

    public var title: String {
        switch self {
        case .overdue: return L("Überfällig", "Overdue")
        case .today: return L("Heute", "Today")
        case .week: return L("Nächste 7 Tage", "Next 7 days")
        case .later: return L("Später", "Later")
        case .unscheduled: return AppText.noDate
        }
    }
}

public struct WidgetGroup: Identifiable, Sendable, Equatable {
    public var kind: WidgetGroupKind
    public var items: [WidgetItem]
    public var id: String { kind.rawValue }

    public init(kind: WidgetGroupKind, items: [WidgetItem]) {
        self.kind = kind
        self.items = items
    }
}

public enum WidgetListPlanner {
    /// Holt bis zu `undated` Aufgaben ohne Termin vor die kommenden Termine, Wichtiges und Neues zuerst.
    /// Ist Platz übrig, folgt der Rest am Ende.
    public static func arranged(_ items: [WidgetItem], now: Date, calendar: Calendar, undated: Int) -> [WidgetItem] {
        var urgent: [WidgetItem] = [], open: [WidgetItem] = [], later: [WidgetItem] = []
        for item in items {
            switch item.schedule.state(now: now, calendar: calendar) {
            case .overdue, .today: urgent.append(item)
            case .unscheduled: open.append(item)
            default: later.append(item)
            }
        }
        open.sort { lhs, rhs in
            if lhs.priority != rhs.priority { return lhs.priority.rawValue > rhs.priority.rawValue }
            return lhs.schedule.createdAt > rhs.schedule.createdAt
        }
        return urgent + Array(open.prefix(undated)) + later + Array(open.dropFirst(undated))
    }

    /// Teilt eine nach Dringlichkeit sortierte Liste in Abschnitte. Höchstens `undated` Zeilen gehen an Aufgaben
    /// ohne Termin, damit das Widget auch Kommendes zeigt.
    public static func groups(_ items: [WidgetItem], now: Date, calendar: Calendar, undated: Int = .max) -> [WidgetGroup] {
        var buckets: [WidgetGroupKind: [WidgetItem]] = [:]
        for item in items {
            let kind: WidgetGroupKind
            switch item.schedule.state(now: now, calendar: calendar) {
            case .overdue: kind = .overdue
            case .today: kind = .today
            case .upcoming: kind = item.schedule.dayDelta(now: now, calendar: calendar) <= 7 ? .week : .later
            case .unscheduled: kind = .unscheduled
            case .past, .completed: continue
            }
            if kind == .unscheduled && (buckets[kind]?.count ?? 0) >= undated { continue }
            buckets[kind, default: []].append(item)
        }
        return WidgetGroupKind.allCases.compactMap { kind in
            buckets[kind].map { WidgetGroup(kind: kind, items: $0) }
        }
    }

    /// Kürzt die Abschnitte so, dass alles in die Höhe passt. Eine Überschrift erscheint nur mit mindestens einer Zeile.
    public static func fitting(_ groups: [WidgetGroup], height: Double, header: Double, row: Double) -> [WidgetGroup] {
        guard row > 0 else { return groups }
        var left = height
        var result: [WidgetGroup] = []
        for group in groups {
            let count = min(group.items.count, Int((left - header) / row))
            guard count > 0 else { break }
            result.append(WidgetGroup(kind: group.kind, items: Array(group.items.prefix(count))))
            left -= header + Double(count) * row
            if count < group.items.count { break }
        }
        return result
    }
}

/// Zeitpunkte für das Widget „Ablaufende Zeit“: Die Zahl der Tage wechselt genau dann, wenn der laufende
/// Stundenzähler auf null steht – also jeweils n × 24 Stunden vor dem Termin.
public enum RunningTimePlanner {
    /// Zeitpunkt, auf den die Uhr herunterzählt. Ein ganztägiges Ereignis beginnt um Mitternacht,
    /// für eine ganztägige Aufgabe bleibt Zeit bis zum Ende des Tages.
    public static func target(for schedule: ItemSchedule, now: Date, calendar: Calendar) -> Date? {
        guard schedule.hasDueDate, !schedule.isCompleted else { return nil }
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        guard schedule.isAllDay else { return due }
        let start = calendar.startOfDay(for: due)
        return schedule.kind == .event ? start : calendar.date(byAdding: .day, value: 1, to: start)
    }

    /// Ganze Tage bis zum Termin und Ende des laufenden 24-Stunden-Abschnitts.
    public static func split(now: Date, due: Date) -> (days: Int, dayEnd: Date)? {
        let remaining = due.timeIntervalSince(now)
        guard remaining > 0 else { return nil }
        let days = Int(remaining / 86_400)
        return (days, due.addingTimeInterval(-TimeInterval(days) * 86_400))
    }

    /// Zeitpunkte, an denen sich etwas ändert: Tageswechsel des Zählers, Mitternacht und am letzten Tag jede
    /// volle Stunde vor dem Termin. Dazwischen läuft die Uhr in iOS von selbst.
    public static func refreshDates(now: Date, due: Date, calendar: Calendar, days: Int = 3) -> [Date] {
        guard let first = split(now: now, due: due) else { return [now] }
        let end = min(due, now.addingTimeInterval(TimeInterval(days) * 86_400))
        var changes: Set<Date> = []
        var next = first.dayEnd
        while next <= end {
            changes.insert(next)
            next = next.addingTimeInterval(86_400)
        }
        var day = calendar.startOfDay(for: now)
        while let midnight = calendar.date(byAdding: .day, value: 1, to: day), midnight <= end {
            changes.insert(midnight)
            day = midnight
        }
        for hour in 0..<24 { changes.insert(due.addingTimeInterval(TimeInterval(-hour * 3600))) }
        return [now] + changes.filter { $0 > now && $0 <= end }.map { $0.addingTimeInterval(1) }.sorted()
    }

    /// Skala bis zum Termin. Der angebrochene Abschnitt zählt mit. Mit `workdays` steht jeder Strich für einen Arbeitstag.
    public static func scale(
        for schedule: ItemSchedule, now: Date, calendar: Calendar, limit: Int, workdays: HolidayRegion? = nil
    ) -> TimeScale {
        let start = schedule.intervalStart(now: now, calendar: calendar)
        if let workdays, let scale = workdayScale(for: schedule, since: start, now: now, calendar: calendar, limit: limit, region: workdays) {
            return scale
        }
        let remaining = target(for: schedule, now: now, calendar: calendar)?.timeIntervalSince(now) ?? 0
        return TimeScale(remaining: remaining, elapsed: now.timeIntervalSince(start), limit: limit)
    }

    /// `nil` in den letzten zwei Tagen und bei Terminen, die für einzelne Striche zu weit weg sind.
    public static func workdayScale(
        for schedule: ItemSchedule, since start: Date, now: Date, calendar: Calendar, limit: Int, region: HolidayRegion
    ) -> TimeScale? {
        guard schedule.state(now: now, calendar: calendar) == .upcoming, schedule.dayDelta(now: now, calendar: calendar) > 1 else { return nil }
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        return TimeScale(
            workdays: Workdays.count(after: now, through: due, region: region, calendar: calendar),
            elapsed: Workdays.count(after: start, through: now, region: region, calendar: calendar), limit: limit
        )
    }

    /// Eintrag ohne eigene Auswahl: der erste angeheftete mit laufender Zeit, sonst der nächste Termin.
    public static func defaultItem(in snapshot: WidgetSnapshot, now: Date, calendar: Calendar) -> WidgetItem? {
        let running = snapshot.upcoming(now: now, calendar: calendar).filter { item in
            target(for: item.schedule, now: now, calendar: calendar).map { $0 > now } ?? false
        }
        return running.first(where: \.isPinned) ?? running.first
    }
}
