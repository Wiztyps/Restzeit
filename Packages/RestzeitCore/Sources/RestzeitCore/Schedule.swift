import Foundation

// MARK: - Grundtypen

/// Art eines Eintrags.
public enum ItemKind: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Ereignis: reiner Countdown (z. B. Geburtstag, Urlaub, Konzert).
    /// Muss nicht abgehakt werden; wiederkehrende Ereignisse laufen automatisch weiter.
    case event
    /// Aufgabe: muss erledigt werden. Wird sie nicht rechtzeitig erledigt,
    /// bleibt sie offen (überfällig), bis sie abgehakt wird.
    case task

    public var id: String { rawValue }
}

/// Wie sich ein Eintrag wiederholt.
public enum RepeatMode: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Einmalig.
    case once
    /// Fester Rhythmus: Termine richten sich nach dem Plan (z. B. immer am 1. des Monats).
    case fixed
    /// Ab Erledigung: Der nächste Termin wird ab dem Tag der Erledigung berechnet.
    case afterCompletion

    public var id: String { rawValue }
}

/// Einheit eines Wiederholungsintervalls.
public enum IntervalUnit: String, Codable, CaseIterable, Sendable, Identifiable {
    case day, week, month, year

    public var id: String { rawValue }
}

/// Wiederholungsregel, z. B. „alle 3 Monate ab Erledigung“.
public struct RepeatRule: Codable, Hashable, Sendable {
    public var mode: RepeatMode
    public var interval: Int
    public var unit: IntervalUnit

    public init(mode: RepeatMode, interval: Int = 1, unit: IntervalUnit = .month) {
        self.mode = mode
        self.interval = max(1, interval)
        self.unit = unit
    }

    /// Einmalig, keine Wiederholung.
    public static let once = RepeatRule(mode: .once)

    public var isRepeating: Bool { mode != .once }
}

// MARK: - Kalender-Hilfen

public extension Calendar {
    /// Addiert `value` Intervalle der Einheit `unit`.
    func adding(_ unit: IntervalUnit, value: Int, to date: Date) -> Date {
        let result: Date?
        switch unit {
        case .day: result = self.date(byAdding: .day, value: value, to: date)
        case .week: result = self.date(byAdding: .day, value: value * 7, to: date)
        case .month: result = self.date(byAdding: .month, value: value, to: date)
        case .year: result = self.date(byAdding: .year, value: value, to: date)
        }
        return result ?? date
    }

    /// Anzahl Kalendertage vom Tag von `a` bis zum Tag von `b` (negativ, wenn `b` davor liegt).
    func dayDistance(from a: Date, to b: Date) -> Int {
        let start = startOfDay(for: a)
        let end = startOfDay(for: b)
        return dateComponents([.day], from: start, to: end).day ?? 0
    }

    /// Ganztägige Termine werden intern auf 12:00 Uhr Ortszeit gelegt. Dadurch
    /// bleibt der Kalendertag auch bei Reisen in andere Zeitzonen stabil.
    func noon(of date: Date) -> Date {
        var components = dateComponents([.year, .month, .day], from: date)
        components.hour = 12
        components.minute = 0
        components.second = 0
        return self.date(from: components) ?? date
    }

    /// Kombiniert den Kalendertag von `day` mit der Uhrzeit von `time`.
    func combine(day: Date, time: Date) -> Date {
        var components = dateComponents([.year, .month, .day], from: day)
        let clock = dateComponents([.hour, .minute, .second], from: time)
        components.hour = clock.hour
        components.minute = clock.minute
        components.second = clock.second
        return self.date(from: components) ?? day
    }

    /// Kalendertag von `day` mit der angegebenen Uhrzeit.
    func date(on day: Date, hour: Int, minute: Int) -> Date {
        var components = dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return self.date(from: components) ?? day
    }
}

// MARK: - Wiederholungs-Engine

/// Berechnet Termine fester Rhythmen. Alle Vorkommen werden vom Ankerdatum aus
/// berechnet (Anker + n × Intervall). So „wandert“ z. B. ein Termin am 31. nicht
/// dauerhaft auf den 28., nur weil der Februar kürzer ist.
public enum Recurrence {
    /// Das `index`-te Vorkommen (0 = Anker).
    public static func occurrence(_ index: Int, anchor: Date, rule: RepeatRule, calendar: Calendar) -> Date {
        calendar.adding(rule.unit, value: index * rule.interval, to: anchor)
    }

    /// Grobe Schätzung des Index nahe `date`; wird anschließend exakt korrigiert.
    static func estimatedIndex(near date: Date, anchor: Date, rule: RepeatRule, calendar: Calendar) -> Int {
        guard date > anchor else { return 0 }
        let units: Int
        switch rule.unit {
        case .day:
            units = calendar.dateComponents([.day], from: anchor, to: date).day ?? 0
        case .week:
            units = (calendar.dateComponents([.day], from: anchor, to: date).day ?? 0) / 7
        case .month:
            units = calendar.dateComponents([.month], from: anchor, to: date).month ?? 0
        case .year:
            units = calendar.dateComponents([.year], from: anchor, to: date).year ?? 0
        }
        return max(0, units / max(1, rule.interval) - 1)
    }

    /// Kleinster Index, dessen Vorkommen `predicate` erfüllt (Vorkommen sind aufsteigend).
    private static func firstIndex(
        near reference: Date,
        anchor: Date,
        rule: RepeatRule,
        calendar: Calendar,
        where predicate: (Date) -> Bool
    ) -> Int {
        var index = estimatedIndex(near: reference, anchor: anchor, rule: rule, calendar: calendar)
        // Falls die Schätzung zu weit gegriffen hat: zurückgehen.
        while index > 0 && predicate(occurrence(index - 1, anchor: anchor, rule: rule, calendar: calendar)) {
            index -= 1
        }
        // Vorwärts bis zum ersten passenden Vorkommen.
        var guardCounter = 0
        while !predicate(occurrence(index, anchor: anchor, rule: rule, calendar: calendar)) && guardCounter < 200_000 {
            index += 1
            guardCounter += 1
        }
        return index
    }

    /// Erstes Vorkommen, das am oder nach `reference` liegt.
    public static func firstOccurrence(onOrAfter reference: Date, anchor: Date, rule: RepeatRule, calendar: Calendar) -> Date {
        let index = firstIndex(near: reference, anchor: anchor, rule: rule, calendar: calendar) { $0 >= reference }
        return occurrence(index, anchor: anchor, rule: rule, calendar: calendar)
    }

    /// Erstes Vorkommen, das echt nach `reference` liegt.
    public static func firstOccurrence(after reference: Date, anchor: Date, rule: RepeatRule, calendar: Calendar) -> Date {
        let index = firstIndex(near: reference, anchor: anchor, rule: rule, calendar: calendar) { $0 > reference }
        return occurrence(index, anchor: anchor, rule: rule, calendar: calendar)
    }

    /// Alle Vorkommen im geschlossenen Zeitraum `start...end`.
    public static func occurrences(
        from start: Date,
        through end: Date,
        anchor: Date,
        rule: RepeatRule,
        calendar: Calendar,
        limit: Int = 500
    ) -> [Date] {
        guard start <= end else { return [] }
        var index = firstIndex(near: start, anchor: anchor, rule: rule, calendar: calendar) { $0 >= start }
        var result: [Date] = []
        var candidate = occurrence(index, anchor: anchor, rule: rule, calendar: calendar)
        while candidate <= end && result.count < limit {
            result.append(candidate)
            index += 1
            candidate = occurrence(index, anchor: anchor, rule: rule, calendar: calendar)
        }
        return result
    }

    /// Index des Vorkommens, das auf denselben Kalendertag wie `date` fällt (0 = Anker).
    public static func index(of date: Date, anchor: Date, rule: RepeatRule, calendar: Calendar) -> Int? {
        let dayStart = calendar.startOfDay(for: date)
        let index = firstIndex(near: dayStart, anchor: anchor, rule: rule, calendar: calendar) { $0 >= dayStart }
        let candidate = occurrence(index, anchor: anchor, rule: rule, calendar: calendar)
        return calendar.isDate(candidate, inSameDayAs: date) ? index : nil
    }
}
