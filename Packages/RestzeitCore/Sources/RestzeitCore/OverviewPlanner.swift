import Foundation

/// Schlanke Angaben eines Eintrags zum Sortieren und Gruppieren.
public struct OverviewEntry: Identifiable, Sendable, Equatable {
    public var id: UUID
    public var title: String
    public var schedule: ItemSchedule
    public var isPinned: Bool
    /// Ordnet Aufgaben ohne Termin: Wichtiges zuerst.
    public var priority: ItemPriority

    public init(id: UUID, title: String, schedule: ItemSchedule, isPinned: Bool, priority: ItemPriority = .none) {
        self.id = id
        self.title = title
        self.schedule = schedule
        self.isPinned = isPinned
        self.priority = priority
    }
}

/// Abschnitte der Übersicht „Alles“, in dieser Reihenfolge.
///
/// „Ohne Termin“ steht gleich nach „Heute“: Diese Aufgaben gehen jederzeit und gingen am Ende unter,
/// sobald viele Kalendertermine davor stehen.
public enum OverviewSectionKind: String, CaseIterable, Sendable {
    /// Gerade angelegt – bleibt oben, bis die Ansicht gewechselt wird.
    case fresh
    case pinned, overdue, today, unscheduled, tomorrow, week, month, later, past, completed

    public var title: String {
        switch self {
        case .fresh: return L("Neu angelegt", "Just added")
        case .pinned: return L("Angeheftet", "Pinned")
        case .overdue: return L("Überfällig", "Overdue")
        case .today: return L("Heute", "Today")
        case .tomorrow: return L("Morgen", "Tomorrow")
        case .week: return L("Nächste 7 Tage", "Next 7 days")
        case .month: return L("Nächste 30 Tage", "Next 30 days")
        case .later: return L("Später", "Later")
        case .unscheduled: return AppText.noDate
        case .past: return L("Vergangen", "Past")
        case .completed: return L("Erledigt & archiviert", "Done & archived")
        }
    }
}

public struct OverviewGroup: Identifiable, Sendable, Equatable {
    public var kind: OverviewSectionKind
    public var ids: [UUID]
    public var id: String { kind.rawValue }

    public init(kind: OverviewSectionKind, ids: [UUID]) {
        self.kind = kind
        self.ids = ids
    }

    /// Zugeklappt sind nur die ersten Einträge zu sehen. „Ohne Termin“ lässt so „Morgen“ in Reichweite, und viele
    /// Kalendertermine füllen nicht die ganze Übersicht. Was bis nächste Woche ansteht, ist immer vollständig.
    private var fold: ListFold? {
        switch kind {
        case .unscheduled: return ListFold(visible: 4, from: 6)
        case .month, .later: return .long
        default: return nil
        }
    }

    public func visibleIDs(isExpanded: Bool) -> [UUID] { isExpanded ? ids : fold?.visible(of: ids) ?? ids }

    public var isCollapsible: Bool { hiddenCount > 0 }

    public var hiddenCount: Int { fold?.hiddenCount(of: ids.count) ?? 0 }
}

/// Kürzt lange Listen auf ihre ersten Einträge.
public struct ListFold: Equatable, Sendable {
    /// So viele Zeilen bleiben stehen.
    public var visible: Int
    /// Erst ab dieser Länge. Für ein, zwei weitere Einträge lohnt sich das Zuklappen nicht.
    public var from: Int

    public static let long = ListFold(visible: 5, from: 9)

    public func visible<Element>(of list: [Element]) -> [Element] { hiddenCount(of: list.count) == 0 ? list : Array(list.prefix(visible)) }

    public func hiddenCount(of count: Int) -> Int { count >= from ? count - visible : 0 }
}

/// Zahlen für die Kacheln der Ansicht „Listen“.
public struct OverviewCounts: Sendable, Equatable {
    public var overdue = 0
    public var today = 0
    public var week = 0
    public var scheduled = 0
    public var unscheduled = 0
    public var pinned = 0
    public var completed = 0
    /// Alles, was noch offen ist oder bevorsteht.
    public var active = 0

    public init() {}
}

public enum OverviewPlanner {
    /// Ein Eintrag mit ausgewertetem Zeitplan (jeder wird nur einmal berechnet).
    private struct Row {
        var entry: OverviewEntry
        var state: DueState
        var due: Date
        var days: Int
    }

    private static func rows(_ entries: [OverviewEntry], now: Date, calendar: Calendar) -> [Row] {
        entries.map { entry in
            let state = entry.schedule.state(now: now, calendar: calendar)
            let due = entry.schedule.effectiveDueDate(now: now, calendar: calendar)
            let days = state == .upcoming ? calendar.dayDistance(from: now, to: due) : 0
            return Row(entry: entry, state: state, due: due, days: days)
        }
    }

    private static func ascending(_ lhs: Row, _ rhs: Row) -> Bool {
        if lhs.due != rhs.due { return lhs.due < rhs.due }
        return lhs.entry.title.localizedCaseInsensitiveCompare(rhs.entry.title) == .orderedAscending
    }

    /// Ohne Termin: Wichtiges zuerst, dann das Neueste.
    private static func undated(_ lhs: Row, _ rhs: Row) -> Bool {
        if lhs.entry.priority != rhs.entry.priority { return lhs.entry.priority.rawValue > rhs.entry.priority.rawValue }
        return lhs.entry.schedule.createdAt > rhs.entry.schedule.createdAt
    }

    /// Gruppen nach Dringlichkeit. Frisch angelegte Einträge stehen ganz oben, neueste zuerst.
    public static func groups(
        _ entries: [OverviewEntry], fresh: [UUID] = [], now: Date, calendar: Calendar, showCompleted: Bool
    ) -> [OverviewGroup] {
        var buckets: [OverviewSectionKind: [Row]] = [:]
        let freshSet = Set(fresh)
        for row in rows(entries, now: now, calendar: calendar) {
            let kind: OverviewSectionKind
            if freshSet.contains(row.entry.id) {
                kind = .fresh
            } else if row.entry.isPinned && row.state != .completed {
                kind = .pinned
            } else {
                switch row.state {
                case .completed: kind = .completed
                case .overdue: kind = .overdue
                case .today: kind = .today
                case .past: kind = .past
                case .unscheduled: kind = .unscheduled
                case .upcoming:
                    switch row.days {
                    case ...1: kind = .tomorrow
                    case ...7: kind = .week
                    case ...31: kind = .month
                    default: kind = .later
                    }
                }
            }
            buckets[kind, default: []].append(row)
        }

        let freshOrder = Dictionary(fresh.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: { first, _ in first })
        return OverviewSectionKind.allCases.compactMap { kind in
            guard var list = buckets[kind], !list.isEmpty, kind != .completed || showCompleted else { return nil }
            switch kind {
            case .fresh:
                list.sort { (freshOrder[$0.entry.id] ?? 0) > (freshOrder[$1.entry.id] ?? 0) }
            case .past:
                list.sort { ascending($1, $0) }
            case .unscheduled:
                list.sort(by: undated)
            case .completed:
                list.sort { ($0.entry.schedule.completedAt ?? .distantPast) > ($1.entry.schedule.completedAt ?? .distantPast) }
            default:
                list.sort(by: ascending)
            }
            return OverviewGroup(kind: kind, ids: list.map(\.entry.id))
        }
    }

    /// Eine einzige Liste mit allem: Überfälliges und Heutiges, dann ohne Termin, Kommendes, Vergangenes, Erledigtes.
    public static func flat(
        _ entries: [OverviewEntry], fresh: [UUID] = [], now: Date, calendar: Calendar, showCompleted: Bool
    ) -> [UUID] {
        func rank(_ state: DueState) -> Int {
            switch state {
            case .overdue, .today: return 0
            case .unscheduled: return 1
            case .upcoming: return 2
            case .past: return 3
            case .completed: return 4
            }
        }
        let freshIDs = fresh.reversed().filter { id in entries.contains { $0.id == id } }
        let freshSet = Set(freshIDs)
        let sorted = rows(entries.filter { !freshSet.contains($0.id) }, now: now, calendar: calendar)
            .filter { showCompleted || $0.state != .completed }
            .sorted { lhs, rhs in
                let left = rank(lhs.state), right = rank(rhs.state)
                if left != right { return left < right }
                switch lhs.state {
                case .past: return ascending(rhs, lhs)
                case .completed:
                    return (lhs.entry.schedule.completedAt ?? .distantPast) > (rhs.entry.schedule.completedAt ?? .distantPast)
                case .unscheduled: return undated(lhs, rhs)
                default: return ascending(lhs, rhs)
                }
            }
        return Array(freshIDs) + sorted.map(\.entry.id)
    }

    public static func counts(_ entries: [OverviewEntry], now: Date, calendar: Calendar) -> OverviewCounts {
        var counts = OverviewCounts()
        for row in rows(entries, now: now, calendar: calendar) {
            if row.entry.isPinned && row.state != .completed { counts.pinned += 1 }
            switch row.state {
            case .overdue:
                counts.overdue += 1
                counts.scheduled += 1
                counts.active += 1
            case .today:
                counts.today += 1
                counts.scheduled += 1
                counts.active += 1
            case .upcoming:
                if row.days <= 7 { counts.week += 1 }
                counts.scheduled += 1
                counts.active += 1
            case .unscheduled:
                counts.unscheduled += 1
                counts.active += 1
            case .completed: counts.completed += 1
            case .past: break
            }
        }
        return counts
    }
}
