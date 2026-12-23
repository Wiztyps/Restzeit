import Foundation

/// Zustand eines Eintrags aus Sicht der Anzeige.
public enum DueState: String, Sendable, CaseIterable {
    /// Einmalige Aufgabe erledigt bzw. Ereignis archiviert.
    case completed
    /// Aufgabe ist überfällig und bleibt offen, bis sie erledigt wird.
    case overdue
    /// Einmaliges Ereignis liegt in der Vergangenheit.
    case past
    /// Heute fällig.
    case today
    /// Liegt in der Zukunft.
    case upcoming
    /// Hat keinen Termin.
    case unscheduled
}

/// Ergebnis beim Erledigen einer Aufgabe.
public struct CompletionOutcome: Sendable, Equatable {
    /// Der aktualisierte Zeitplan (neuer Termin bzw. als erledigt markiert).
    public var updated: ItemSchedule
    /// Termin, der zum Zeitpunkt der Erledigung galt.
    public var dueDateAtCompletion: Date
    /// Zeitpunkt der Erledigung.
    public var completedAt: Date
    /// Verspätung in Kalendertagen (0 = pünktlich oder früher).
    public var daysLate: Int
    /// Nächster Termin (nil bei einmaligen Aufgaben).
    public var nextDueDate: Date?
}

/// Der reine Zeitplan eines Eintrags – unabhängig von Speicherung und UI.
/// App (SwiftData) und Widgets (JSON-Schnappschuss) bilden ihre Daten auf diesen Typ ab.
public struct ItemSchedule: Codable, Hashable, Sendable {
    public var kind: ItemKind
    /// Aktueller Termin. Bei Aufgaben der offene Fälligkeitstermin,
    /// bei wiederkehrenden Ereignissen der zuletzt gespeicherte Termin.
    public var dueDate: Date
    public var isAllDay: Bool
    public var rule: RepeatRule
    /// Ursprung des festen Rhythmus (erstes Vorkommen, z. B. Geburtsdatum).
    public var anchorDate: Date
    /// Einmalige Aufgabe erledigt bzw. Ereignis archiviert.
    public var isCompleted: Bool
    public var completedAt: Date?
    /// Zeitpunkt der letzten Erledigung (für Fortschrittsanzeige bei „ab Erledigung“).
    public var lastCompletedAt: Date?
    public var createdAt: Date
    /// `false`: Eintrag ohne Termin. `dueDate` ist dann ohne Bedeutung.
    public var hasDueDate: Bool

    public init(
        kind: ItemKind,
        dueDate: Date,
        isAllDay: Bool = true,
        rule: RepeatRule = .once,
        anchorDate: Date? = nil,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        lastCompletedAt: Date? = nil,
        createdAt: Date = Date(),
        hasDueDate: Bool = true
    ) {
        self.kind = kind
        self.dueDate = dueDate
        self.isAllDay = isAllDay
        // Ohne Termin gibt es nichts, was sich wiederholen könnte.
        self.rule = hasDueDate ? rule : .once
        self.anchorDate = anchorDate ?? dueDate
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.lastCompletedAt = lastCompletedAt
        self.createdAt = createdAt
        self.hasDueDate = hasDueDate
    }

    /// Eintrag ohne Termin.
    public static func unscheduled(kind: ItemKind = .task, createdAt: Date = Date()) -> ItemSchedule {
        ItemSchedule(kind: kind, dueDate: createdAt, createdAt: createdAt, hasDueDate: false)
    }

    enum CodingKeys: String, CodingKey {
        case kind, dueDate, isAllDay, rule, anchorDate, isCompleted, completedAt, lastCompletedAt, createdAt, hasDueDate
    }

    /// Tolerant gegenüber älteren Datenständen (Version 1.0 kannte `hasDueDate` nicht).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(ItemKind.self, forKey: .kind)
        dueDate = try c.decode(Date.self, forKey: .dueDate)
        isAllDay = try c.decode(Bool.self, forKey: .isAllDay)
        rule = try c.decode(RepeatRule.self, forKey: .rule)
        anchorDate = try c.decode(Date.self, forKey: .anchorDate)
        isCompleted = try c.decode(Bool.self, forKey: .isCompleted)
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
        lastCompletedAt = try c.decodeIfPresent(Date.self, forKey: .lastCompletedAt)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        hasDueDate = try c.decodeIfPresent(Bool.self, forKey: .hasDueDate) ?? true
    }

    /// Ereignisse mit Wiederholung springen automatisch auf den nächsten Termin.
    public var rollsOverAutomatically: Bool {
        kind == .event && rule.mode != .once
    }

    /// Für Ereignisse wird jede Wiederholung als fester Rhythmus behandelt.
    var effectiveRule: RepeatRule {
        if kind == .event && rule.mode == .afterCompletion {
            return RepeatRule(mode: .fixed, interval: rule.interval, unit: rule.unit)
        }
        return rule
    }

    // MARK: Termin & Zustand

    /// Der für die Anzeige maßgebliche Termin. Ohne Termin: ferne Zukunft (sortiert ans Ende).
    public func effectiveDueDate(now: Date, calendar: Calendar) -> Date {
        guard hasDueDate else { return .distantFuture }
        guard rollsOverAutomatically, !isCompleted else { return dueDate }
        let reference = isAllDay ? calendar.startOfDay(for: now) : now
        return Recurrence.firstOccurrence(onOrAfter: reference, anchor: anchorDate, rule: effectiveRule, calendar: calendar)
    }

    /// Kalendertage bis zum maßgeblichen Termin (negativ = vergangen/überfällig).
    public func dayDelta(now: Date, calendar: Calendar) -> Int {
        calendar.dayDistance(from: now, to: effectiveDueDate(now: now, calendar: calendar))
    }

    /// Steht in den nächsten sieben Tagen an, heute ausgenommen. Entspricht `OverviewCounts.week`.
    public func isComingWeek(now: Date, calendar: Calendar) -> Bool {
        state(now: now, calendar: calendar) == .upcoming && dayDelta(now: now, calendar: calendar) <= 7
    }

    public func state(now: Date, calendar: Calendar) -> DueState {
        if isCompleted { return .completed }
        guard hasDueDate else { return .unscheduled }
        let due = effectiveDueDate(now: now, calendar: calendar)
        let days = calendar.dayDistance(from: now, to: due)
        let isPast = isAllDay ? days < 0 : due < now
        if isPast { return kind == .task ? .overdue : .past }
        return days == 0 ? .today : .upcoming
    }

    /// Ist der Eintrag noch „aktiv“ (nicht erledigt und kein vergangenes Ereignis)?
    public func isActive(now: Date, calendar: Calendar) -> Bool {
        switch state(now: now, calendar: calendar) {
        case .completed, .past: return false
        case .overdue, .today, .upcoming, .unscheduled: return true
        }
    }

    // MARK: Aktionen

    /// Erledigt die Aufgabe zum Zeitpunkt `completionDate`.
    ///
    /// - Einmalig: wird als erledigt markiert.
    /// - Fester Rhythmus: nächster Termin laut Plan nach dem aktuellen Termin
    ///   (verpasste Termine können mit `catchingUp` übersprungen werden).
    /// - Ab Erledigung: nächster Termin = Erledigungstag + Intervall.
    public func completing(at completionDate: Date, calendar: Calendar) -> CompletionOutcome {
        var updated = self
        // Ohne Termin gibt es kein „zu spät“: Als Termin gilt dann der Zeitpunkt der Erledigung.
        let dueAtCompletion = hasDueDate ? dueDate : completionDate
        let late = max(0, calendar.dayDistance(from: dueAtCompletion, to: completionDate))
        updated.lastCompletedAt = completionDate
        var next: Date?

        switch effectiveRule.mode {
        case .once:
            updated.isCompleted = true
            updated.completedAt = completionDate
        case .fixed:
            let nextDate = Recurrence.firstOccurrence(after: dueDate, anchor: anchorDate, rule: effectiveRule, calendar: calendar)
            updated.dueDate = nextDate
            next = nextDate
        case .afterCompletion:
            let base = isAllDay
                ? calendar.noon(of: completionDate)
                : calendar.combine(day: completionDate, time: dueDate)
            let nextDate = calendar.adding(rule.unit, value: rule.interval, to: base)
            updated.dueDate = nextDate
            updated.anchorDate = nextDate
            next = nextDate
        }

        return CompletionOutcome(
            updated: updated,
            dueDateAtCompletion: dueAtCompletion,
            completedAt: completionDate,
            daysLate: late,
            nextDueDate: next
        )
    }

    /// Überspringt den aktuellen Termin einer wiederkehrenden Aufgabe (ohne Erledigung).
    /// Gibt `nil` zurück, wenn nichts übersprungen werden kann.
    public func skipping(calendar: Calendar) -> ItemSchedule? {
        guard !isCompleted else { return nil }
        var updated = self
        switch effectiveRule.mode {
        case .once:
            return nil
        case .fixed:
            updated.dueDate = Recurrence.firstOccurrence(after: dueDate, anchor: anchorDate, rule: effectiveRule, calendar: calendar)
        case .afterCompletion:
            updated.dueDate = calendar.adding(rule.unit, value: rule.interval, to: dueDate)
            updated.anchorDate = updated.dueDate
        }
        return updated
    }

    /// Anzahl verpasster Termine einer Aufgabe mit festem Rhythmus
    /// (Termine zwischen dem aktuellen Termin und heute, exklusive heute).
    public func missedOccurrences(now: Date, calendar: Calendar) -> Int {
        guard kind == .task, hasDueDate, effectiveRule.mode == .fixed, !isCompleted else { return 0 }
        let todayStart = calendar.startOfDay(for: now)
        guard dueDate < todayStart else { return 0 }
        let dates = Recurrence.occurrences(
            from: dueDate,
            through: todayStart.addingTimeInterval(-1),
            anchor: anchorDate,
            rule: effectiveRule,
            calendar: calendar,
            limit: 10_000
        )
        return dates.filter { $0 > dueDate }.count
    }

    /// Springt bei festem Rhythmus auf den ersten Termin ab heute (verpasste Termine überspringen).
    public func catchingUp(now: Date, calendar: Calendar) -> ItemSchedule {
        guard hasDueDate, effectiveRule.mode == .fixed, !isCompleted else { return self }
        var updated = self
        let reference = isAllDay ? calendar.startOfDay(for: now) : now
        let next = Recurrence.firstOccurrence(onOrAfter: reference, anchor: anchorDate, rule: effectiveRule, calendar: calendar)
        if next > dueDate { updated.dueDate = next }
        return updated
    }

    /// Verschiebt nur den aktuellen Termin (der Plan eines festen Rhythmus bleibt erhalten).
    public func postponed(to newDate: Date, calendar: Calendar) -> ItemSchedule {
        var updated = self
        updated.hasDueDate = true
        updated.dueDate = isAllDay ? calendar.noon(of: newDate) : newDate
        switch effectiveRule.mode {
        case .once, .afterCompletion:
            updated.anchorDate = updated.dueDate
        case .fixed:
            break
        }
        return updated
    }

    /// Macht eine erledigte einmalige Aufgabe wieder offen.
    public func reopened() -> ItemSchedule {
        var updated = self
        updated.isCompleted = false
        updated.completedAt = nil
        return updated
    }

    // MARK: Vorschau & Auswertung

    /// Die nächsten `count` Termine (bei „ab Erledigung“ nur der aktuelle Termin).
    public func upcomingDates(count: Int, now: Date, calendar: Calendar) -> [Date] {
        guard count > 0, hasDueDate, !isCompleted else { return [] }
        let first = effectiveDueDate(now: now, calendar: calendar)
        guard effectiveRule.mode == .fixed else { return [first] }
        var result = [first]
        while result.count < count, let last = result.last {
            result.append(Recurrence.firstOccurrence(after: last, anchor: anchorDate, rule: effectiveRule, calendar: calendar))
        }
        return result
    }

    /// Alle Termine im Zeitraum (für die Kalenderansicht).
    public func occurrences(in interval: DateInterval, now: Date, calendar: Calendar, limit: Int = 62) -> [Date] {
        guard hasDueDate, !isCompleted else { return [] }
        switch effectiveRule.mode {
        case .once, .afterCompletion:
            return interval.contains(dueDate) ? [dueDate] : []
        case .fixed:
            if kind == .event {
                return Recurrence.occurrences(
                    from: interval.start, through: interval.end,
                    anchor: anchorDate, rule: effectiveRule, calendar: calendar, limit: limit
                )
            }
            // Aufgaben: aktueller (ggf. überfälliger) Termin plus geplante Folgetermine.
            var result: [Date] = []
            if interval.contains(dueDate) { result.append(dueDate) }
            let start = max(interval.start, dueDate)
            let following = Recurrence.occurrences(
                from: start, through: interval.end,
                anchor: anchorDate, rule: effectiveRule, calendar: calendar, limit: limit
            ).filter { $0 > dueDate }
            result.append(contentsOf: following)
            return Array(result.prefix(limit))
        }
    }

    /// Fortschritt im aktuellen Intervall (0…1), z. B. für Ringe in Widgets.
    public func progress(now: Date, calendar: Calendar) -> Double? {
        if isCompleted { return 1 }
        guard hasDueDate else { return nil }
        let end = effectiveDueDate(now: now, calendar: calendar)
        let start = intervalStart(now: now, calendar: calendar)
        guard end > start else { return nil }
        let value = now.timeIntervalSince(start) / end.timeIntervalSince(start)
        return min(1, max(0, value))
    }

    /// Beginn des laufenden Intervalls: angelegt, voriger Termin oder zuletzt erledigt.
    public func intervalStart(now: Date, calendar: Calendar) -> Date {
        let end = effectiveDueDate(now: now, calendar: calendar)
        var start: Date
        switch effectiveRule.mode {
        case .once:
            start = createdAt
        case .fixed:
            start = calendar.adding(rule.unit, value: -rule.interval, to: end)
            if kind == .task, let last = lastCompletedAt, last > start, last < end {
                start = last
            }
        case .afterCompletion:
            start = lastCompletedAt ?? calendar.adding(rule.unit, value: -rule.interval, to: end)
        }
        return start
    }

    /// Wievieltes Vorkommen eines jährlichen Ereignisses (z. B. „wird 35“).
    public func yearCount(now: Date, calendar: Calendar) -> Int? {
        guard kind == .event, hasDueDate, effectiveRule.mode == .fixed, rule.unit == .year, rule.interval == 1 else { return nil }
        let due = effectiveDueDate(now: now, calendar: calendar)
        guard let index = Recurrence.index(of: due, anchor: anchorDate, rule: effectiveRule, calendar: calendar),
              index > 0 else { return nil }
        return index
    }

    /// Wäre die Aufgabe heute erledigt: wann wäre der nächste Termin?
    public func nextDueIfCompleted(at date: Date, calendar: Calendar) -> Date? {
        guard kind == .task, !isCompleted else { return nil }
        return completing(at: date, calendar: calendar).nextDueDate
    }
}
