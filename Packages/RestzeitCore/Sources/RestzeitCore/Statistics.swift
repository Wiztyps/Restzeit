import Foundation

// MARK: - Eingaben

public struct StatsCompletion: Sendable, Equatable {
    public var completedAt: Date
    public var dueDate: Date
    public var wasSkipped: Bool

    public init(completedAt: Date, dueDate: Date, wasSkipped: Bool = false) {
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.wasSkipped = wasSkipped
    }
}

public struct StatsItem: Sendable, Identifiable {
    public var id: UUID
    public var title: String
    public var categoryID: UUID?
    public var schedule: ItemSchedule
    public var completions: [StatsCompletion]

    public init(id: UUID, title: String, categoryID: UUID?, schedule: ItemSchedule, completions: [StatsCompletion]) {
        self.id = id
        self.title = title
        self.categoryID = categoryID
        self.schedule = schedule
        self.completions = completions
    }
}

// MARK: - Ergebnisse

public struct StatsSummary: Sendable, Equatable {
    public var openTasks: Int
    public var overdueTasks: Int
    public var dueToday: Int
    public var dueNext7Days: Int
    public var upcomingEvents: Int
    public var completedLast30Days: Int
    /// Anteil pünktlicher Erledigungen der letzten 90 Tage (0…1).
    public var onTimeRate: Double?
    /// Durchschnittliche Verspätung (Tage) verspäteter Erledigungen der letzten 90 Tage.
    public var averageDelayDays: Double?
}

public struct WeekBucket: Sendable, Equatable, Identifiable {
    public var weekStart: Date
    public var tasks: Int
    public var events: Int
    public var id: Date { weekStart }
}

public struct MonthBucket: Sendable, Equatable, Identifiable {
    public var monthStart: Date
    public var onTime: Int
    public var late: Int
    public var id: Date { monthStart }
}

public struct CategoryShare: Sendable, Equatable, Identifiable {
    public var categoryID: UUID?
    public var count: Int
    public var id: String { categoryID?.uuidString ?? "none" }
}

public struct LateItem: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var title: String
    public var lateCount: Int
    public var totalCount: Int
    public var averageDelayDays: Double
}

// MARK: - Berechnung

public enum StatisticsEngine {

    static func isOnTime(_ completion: StatsCompletion, calendar: Calendar) -> Bool {
        calendar.dayDistance(from: completion.dueDate, to: completion.completedAt) <= 0
    }

    static func delay(_ completion: StatsCompletion, calendar: Calendar) -> Int {
        max(0, calendar.dayDistance(from: completion.dueDate, to: completion.completedAt))
    }

    public static func summary(items: [StatsItem], now: Date, calendar: Calendar) -> StatsSummary {
        var open = 0, overdue = 0, today = 0, next7 = 0, events = 0
        for item in items {
            let schedule = item.schedule
            let state = schedule.state(now: now, calendar: calendar)
            let delta = schedule.dayDelta(now: now, calendar: calendar)
            switch state {
            case .completed, .past:
                continue
            case .overdue:
                overdue += 1
                open += 1
            case .today:
                today += 1
                if schedule.kind == .task { open += 1 } else { events += 1 }
            case .upcoming:
                if schedule.kind == .task { open += 1 } else { events += 1 }
                if delta <= 7 { next7 += 1 }
            }
        }

        let all = items.flatMap { $0.completions }.filter { !$0.wasSkipped }
        let last30 = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        let last90 = calendar.date(byAdding: .day, value: -90, to: now) ?? now
        let completed30 = all.filter { $0.completedAt >= last30 && $0.completedAt <= now }.count
        let recent = all.filter { $0.completedAt >= last90 && $0.completedAt <= now }
        let onTime = recent.filter { isOnTime($0, calendar: calendar) }.count
        let late = recent.filter { !isOnTime($0, calendar: calendar) }
        let averageDelay = late.isEmpty
            ? nil
            : Double(late.map { delay($0, calendar: calendar) }.reduce(0, +)) / Double(late.count)

        return StatsSummary(
            openTasks: open,
            overdueTasks: overdue,
            dueToday: today,
            dueNext7Days: next7,
            upcomingEvents: events,
            completedLast30Days: completed30,
            onTimeRate: recent.isEmpty ? nil : Double(onTime) / Double(recent.count),
            averageDelayDays: averageDelay
        )
    }

    /// Anstehende Termine pro Woche (inkl. Wiederholungen) ab der aktuellen Woche.
    public static func upcomingPerWeek(items: [StatsItem], now: Date, weeks: Int, calendar: Calendar) -> [WeekBucket] {
        guard weeks > 0, let firstWeek = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        let todayStart = calendar.startOfDay(for: now)
        var buckets: [WeekBucket] = []
        for offset in 0..<weeks {
            guard let start = calendar.date(byAdding: .day, value: 7 * offset, to: firstWeek.start),
                  let end = calendar.date(byAdding: .day, value: 7, to: start) else { continue }
            let lower = max(start, todayStart)
            let upper = end.addingTimeInterval(-1)
            var tasks = 0, events = 0
            if lower < upper {
                let interval = DateInterval(start: lower, end: upper)
                for item in items {
                    let count = item.schedule.occurrences(in: interval, now: now, calendar: calendar).count
                    if item.schedule.kind == .task { tasks += count } else { events += count }
                }
            }
            buckets.append(WeekBucket(weekStart: start, tasks: tasks, events: events))
        }
        return buckets
    }

    /// Erledigungen pro Monat (pünktlich/verspätet) der letzten `months` Monate inkl. aktuellem.
    public static func completionsPerMonth(items: [StatsItem], now: Date, months: Int, calendar: Calendar) -> [MonthBucket] {
        guard months > 0, let currentMonth = calendar.dateInterval(of: .month, for: now) else { return [] }
        let all = items.flatMap { $0.completions }.filter { !$0.wasSkipped }
        var buckets: [MonthBucket] = []
        for offset in stride(from: months - 1, through: 0, by: -1) {
            guard let start = calendar.date(byAdding: .month, value: -offset, to: currentMonth.start),
                  let end = calendar.date(byAdding: .month, value: 1, to: start) else { continue }
            let inMonth = all.filter { $0.completedAt >= start && $0.completedAt < end }
            let onTime = inMonth.filter { isOnTime($0, calendar: calendar) }.count
            buckets.append(MonthBucket(monthStart: start, onTime: onTime, late: inMonth.count - onTime))
        }
        return buckets
    }

    /// Aktive Einträge je Kategorie (absteigend).
    public static func categoryShares(items: [StatsItem], now: Date, calendar: Calendar) -> [CategoryShare] {
        var counts: [UUID?: Int] = [:]
        for item in items where item.schedule.isActive(now: now, calendar: calendar) {
            counts[item.categoryID, default: 0] += 1
        }
        return counts
            .map { CategoryShare(categoryID: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.id < $1.id : $0.count > $1.count }
    }

    /// Aufgaben, die häufig zu spät erledigt werden.
    public static func frequentlyLate(items: [StatsItem], calendar: Calendar, limit: Int = 5) -> [LateItem] {
        var result: [LateItem] = []
        for item in items {
            let done = item.completions.filter { !$0.wasSkipped }
            guard done.count >= 2 else { continue }
            let late = done.filter { !isOnTime($0, calendar: calendar) }
            guard !late.isEmpty else { continue }
            let average = Double(late.map { delay($0, calendar: calendar) }.reduce(0, +)) / Double(late.count)
            result.append(LateItem(
                id: item.id, title: item.title, lateCount: late.count,
                totalCount: done.count, averageDelayDays: average
            ))
        }
        return Array(result.sorted {
            let left = Double($0.lateCount) / Double($0.totalCount)
            let right = Double($1.lateCount) / Double($1.totalCount)
            return left == right ? $0.lateCount > $1.lateCount : left > right
        }.prefix(limit))
    }
}
