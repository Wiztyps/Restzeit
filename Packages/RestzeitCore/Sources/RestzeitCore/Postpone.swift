import Foundation

/// Vorschläge zum schnellen Verschieben einer Aufgabe.
public enum PostponeTarget: String, CaseIterable, Sendable, Identifiable {
    case today, tomorrow, weekend, nextWeek

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: return L("Heute", "Today")
        case .tomorrow: return L("Morgen", "Tomorrow")
        case .weekend: return L("Wochenende", "Weekend")
        case .nextWeek: return L("Nächste Woche", "Next week")
        }
    }
}

public struct PostponeChoice: Identifiable, Equatable, Sendable {
    public var target: PostponeTarget
    public var date: Date
    public var id: String { target.rawValue }
}

public enum PostponePlanner {
    /// Passende Vorschläge in zeitlicher Reihenfolge. Was auf denselben Tag fiele wie ein früherer Vorschlag oder der
    /// jetzige Termin, fehlt.
    ///
    /// - Parameter skipsWeekend: Für Aufgaben, bei denen nur Arbeitstage zählen.
    public static func choices(
        for schedule: ItemSchedule, now: Date, calendar: Calendar, skipsWeekend: Bool = false
    ) -> [PostponeChoice] {
        // Samstag bzw. Montag, immer erst nach heute
        func next(_ weekday: Int) -> Int { (weekday - calendar.component(.weekday, from: now) + 6) % 7 + 1 }
        let isWeekend = [1, 7].contains(calendar.component(.weekday, from: now))
        // Heute um 9 fällig und schon vorbei: Dann ist „Heute“ ein sinnvoller Vorschlag, sonst stünde sie schon dort.
        let isOverdue = schedule.state(now: now, calendar: calendar) == .overdue
        let current = schedule.hasDueDate && !isOverdue ? calendar.dayDistance(from: now, to: schedule.dueDate) : nil
        var used = Set<Int>()
        return PostponeTarget.allCases.compactMap { target in
            let days: Int
            switch target {
            case .today: days = 0
            case .tomorrow: days = 1
            case .weekend:
                // Am Wochenende selbst wäre erst das nächste gemeint, das versteht niemand so.
                guard !skipsWeekend, !isWeekend else { return nil }
                days = next(7)
            case .nextWeek: days = next(2)
            }
            guard days != current, used.insert(days).inserted else { return nil }
            return PostponeChoice(target: target, date: date(in: days, for: schedule, now: now, calendar: calendar))
        }
    }

    /// Termin in `days` Tagen, mit Uhrzeit zur selben Zeit. Ist sie heute schon vorbei, gilt die nächste volle Stunde.
    /// Sonst wäre die Aufgabe sofort wieder überfällig.
    public static func date(in days: Int, for schedule: ItemSchedule, now: Date, calendar: Calendar) -> Date {
        let day = calendar.date(byAdding: .day, value: days, to: now) ?? now
        guard schedule.hasDueDate, !schedule.isAllDay else { return calendar.noon(of: day) }
        let sameTime = calendar.combine(day: day, time: schedule.dueDate)
        guard sameTime <= now else { return sameTime }
        let hour = calendar.dateInterval(of: .hour, for: now)?.end ?? now.addingTimeInterval(3600)
        // Kurz vor Mitternacht bleibt nur der Rest des Tages.
        return calendar.isDate(hour, inSameDayAs: now) ? hour : calendar.date(on: now, hour: 23, minute: 59)
    }
}
