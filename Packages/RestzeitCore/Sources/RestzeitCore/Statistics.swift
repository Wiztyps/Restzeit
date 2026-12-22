import Foundation

// MARK: - Eingaben

public struct StatsCompletion: Sendable, Equatable {
    public var completedAt: Date
    public var dueDate: Date
    public var wasSkipped: Bool
    /// Erledigungen ohne Termin zählen als erledigt, aber nicht zur Pünktlichkeit.
    public var hadDueDate: Bool

    public init(completedAt: Date, dueDate: Date, wasSkipped: Bool = false, hadDueDate: Bool = true) {
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.wasSkipped = wasSkipped
        self.hadDueDate = hadDueDate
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
    /// Offene Aufgaben ohne Termin (in `openTasks` enthalten).
    public var unscheduledTasks: Int
    public var completedLast30Days: Int
    /// Erledigungen mit Termin in den letzten 90 Tagen – Grundlage der Pünktlichkeit.
    public var ratedCompletions: Int
    public var onTimeCompletions: Int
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
        var open = 0, overdue = 0, today = 0, next7 = 0, events = 0, unscheduled = 0
        for item in items {
            let schedule = item.schedule
            let state = schedule.state(now: now, calendar: calendar)
            let delta = schedule.dayDelta(now: now, calendar: calendar)
            switch state {
            case .completed, .past:
                continue
            case .unscheduled:
                if schedule.kind == .task {
                    open += 1
                    unscheduled += 1
                }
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
        let recent = all.filter { $0.hadDueDate && $0.completedAt >= last90 && $0.completedAt <= now }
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
            unscheduledTasks: unscheduled,
            completedLast30Days: completed30,
            ratedCompletions: recent.count,
            onTimeCompletions: onTime,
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
            let onTime = inMonth.filter { !$0.hadDueDate || isOnTime($0, calendar: calendar) }.count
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
            let done = item.completions.filter { !$0.wasSkipped && $0.hadDueDate }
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

// MARK: - Auswertung eines Zeitraums

/// Zeitraum der Statistik, immer bis heute.
public enum StatsPeriod: String, CaseIterable, Sendable, Identifiable {
    case week, month, year

    public var id: String { rawValue }

    /// Länge in Tagen (für den Vergleich mit dem gleich langen Zeitraum davor).
    public var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .year: return 365
        }
    }

    public var title: String {
        switch self {
        case .week: return L("Woche", "Week")
        case .month: return L("Monat", "Month")
        case .year: return L("Jahr", "Year")
        }
    }

    /// „Letzte 30 Tage“
    public var subtitle: String {
        switch self {
        case .week: return L("Letzte 7 Tage", "Last 7 days")
        case .month: return L("Letzte 30 Tage", "Last 30 days")
        case .year: return L("Letzte 12 Monate", "Last 12 months")
        }
    }
}

/// Balken im Verlauf der Erledigungen: ein Tag, eine Woche oder ein Monat.
public struct CompletionBucket: Sendable, Equatable, Identifiable {
    public var start: Date
    public var onTime: Int
    public var late: Int
    public var id: Date { start }
    public var total: Int { onTime + late }
}

public struct PeriodStats: Sendable, Equatable {
    public var completed: Int
    /// Erledigungen mit Termin (nur sie können pünktlich sein).
    public var rated: Int
    public var onTime: Int
    public var averageDelayDays: Double?
    /// Zum Vergleich: Anteil im gleich langen Zeitraum davor.
    public var previousRate: Double?
    /// So viele Aufgaben in Folge zuletzt pünktlich erledigt.
    public var onTimeStreak: Int
    public var buckets: [CompletionBucket]

    public var rate: Double? { rated == 0 ? nil : Double(onTime) / Double(rated) }

    /// Veränderung in Prozentpunkten, falls vergleichbar.
    public var change: Int? {
        guard let rate, let previousRate else { return nil }
        return Int((rate * 100).rounded()) - Int((previousRate * 100).rounded())
    }
}

public extension StatisticsEngine {
    static func period(_ period: StatsPeriod, items: [StatsItem], now: Date, calendar: Calendar) -> PeriodStats {
        let all = items.flatMap(\.completions).filter { !$0.wasSkipped && $0.completedAt <= now }
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -(period.days - 1), to: today) ?? today
        let before = calendar.date(byAdding: .day, value: -period.days, to: start) ?? start

        let current = all.filter { $0.completedAt >= start }
        let rated = current.filter(\.hadDueDate)
        let onTime = rated.filter { isOnTime($0, calendar: calendar) }.count
        let late = rated.filter { !isOnTime($0, calendar: calendar) }
        let earlier = all.filter { $0.hadDueDate && $0.completedAt >= before && $0.completedAt < start }
        let earlierOnTime = earlier.filter { isOnTime($0, calendar: calendar) }.count
        let streak = all.filter(\.hadDueDate)
            .sorted { $0.completedAt > $1.completedAt }
            .prefix { isOnTime($0, calendar: calendar) }
            .count

        return PeriodStats(
            completed: current.count,
            rated: rated.count,
            onTime: onTime,
            averageDelayDays: late.isEmpty
                ? nil
                : Double(late.map { delay($0, calendar: calendar) }.reduce(0, +)) / Double(late.count),
            previousRate: earlier.isEmpty ? nil : Double(earlierOnTime) / Double(earlier.count),
            onTimeStreak: streak,
            buckets: buckets(period, completions: all, today: today, calendar: calendar)
        )
    }

    private static func buckets(
        _ period: StatsPeriod, completions: [StatsCompletion], today: Date, calendar: Calendar
    ) -> [CompletionBucket] {
        var intervals: [(start: Date, end: Date)] = []
        switch period {
        case .week:
            for offset in stride(from: 6, through: 0, by: -1) {
                guard let start = calendar.date(byAdding: .day, value: -offset, to: today),
                      let end = calendar.date(byAdding: .day, value: 1, to: start) else { continue }
                intervals.append((start, end))
            }
        case .month:
            guard let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return [] }
            for offset in stride(from: 4, through: 0, by: -1) {
                guard let start = calendar.date(byAdding: .day, value: -7 * offset, to: week.start),
                      let end = calendar.date(byAdding: .day, value: 7, to: start) else { continue }
                intervals.append((start, end))
            }
        case .year:
            guard let month = calendar.dateInterval(of: .month, for: today) else { return [] }
            for offset in stride(from: 11, through: 0, by: -1) {
                guard let start = calendar.date(byAdding: .month, value: -offset, to: month.start),
                      let end = calendar.date(byAdding: .month, value: 1, to: start) else { continue }
                intervals.append((start, end))
            }
        }
        return intervals.map { interval in
            let inside = completions.filter { $0.completedAt >= interval.start && $0.completedAt < interval.end }
            let onTime = inside.filter { !$0.hadDueDate || isOnTime($0, calendar: calendar) }.count
            return CompletionBucket(start: interval.start, onTime: onTime, late: inside.count - onTime)
        }
    }
}
