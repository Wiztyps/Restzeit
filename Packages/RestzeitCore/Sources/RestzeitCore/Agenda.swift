import Foundation

/// Was im Kalender steht: ein Eintrag, ein Termin aus einem iOS-Kalender oder etwas Erledigtes.
public struct AgendaItem: Equatable, Sendable {
    public enum Source: Hashable, Sendable {
        case entry(UUID)
        case event(String)
        case completion(UUID)
    }

    public var source: Source
    public var title: String
    public var start: Date
    /// Zählt nicht mehr mit. Ohne Dauer gleich dem Beginn, bei Ganztägigem 0 Uhr am Tag danach.
    public var end: Date
    public var isAllDay: Bool

    public init(source: Source, title: String, start: Date, end: Date, isAllDay: Bool) {
        self.source = source
        self.title = title
        self.start = start
        self.end = max(start, end)
        self.isAllDay = isAllDay
    }

    /// Termin aus einem iOS-Kalender. Ganztägige enden dort um 23:59 Uhr oder um 0 Uhr am Folgetag.
    public init(eventID: String, title: String, start: Date, end: Date, isAllDay: Bool, calendar: Calendar) {
        guard isAllDay else {
            self.init(source: .event(eventID), title: title, start: start, end: end, isAllDay: false)
            return
        }
        let first = calendar.startOfDay(for: start)
        let last = max(first, calendar.startOfDay(for: end.addingTimeInterval(-1)))
        self.init(source: .event(eventID), title: title, start: first, end: calendar.adding(.day, value: 1, to: last), isAllDay: true)
    }
}

/// Inhalt der Spalte mit der Uhrzeit.
public enum AgendaTime: Equatable, Sendable {
    case allDay
    case from(Date, to: Date?)
    /// Letzter Tag eines Termins, der an einem früheren Tag begonnen hat.
    case until(Date)
}

/// Ein Termin an einem bestimmten Tag. Mehrtägiges ergibt mehrere davon.
public struct AgendaSlot: Identifiable, Equatable, Sendable {
    public struct ID: Hashable, Sendable {
        var source: AgendaItem.Source
        var day: Date
        var start: Date
    }

    public var item: AgendaItem
    public var day: Date
    public var time: AgendaTime
    /// Letzter Tag, nur bei Mehrtägigem.
    public var lastDay: Date?

    public var id: ID { ID(source: item.source, day: day, start: item.start) }

    public var isCompletion: Bool {
        if case .completion = item.source { return true }
        return false
    }

    /// Ganztägiges, dann was vom Vortag noch läuft, dann nach Uhrzeit, Erledigtes am Ende.
    fileprivate var rank: Int {
        if isCompletion { return 3 }
        switch time {
        case .allDay: return 0
        case .until: return 1
        case .from: return 2
        }
    }
}

public struct AgendaDay: Identifiable, Equatable, Sendable {
    public var date: Date
    public var slots: [AgendaSlot]
    public var id: Date { date }

    public init(date: Date, slots: [AgendaSlot]) {
        self.date = date
        self.slots = slots
    }
}

public enum AgendaPlanner {
    /// Ab dem Tag von `start` so viele Tage voraus. Der letzte Tag gehört ganz dazu.
    public static func interval(from start: Date, days: Int, calendar: Calendar) -> DateInterval {
        let first = calendar.startOfDay(for: start)
        let end = calendar.adding(.day, value: max(0, days) + 1, to: first)
        return DateInterval(start: first, end: max(first, end.addingTimeInterval(-1)))
    }

    /// Alle Termine eines Eintrags, die in den Zeitraum fallen oder hineinreichen.
    public static func items(
        id: UUID, title: String, schedule: ItemSchedule, durationMinutes: Int, in interval: DateInterval, now: Date, calendar: Calendar
    ) -> [AgendaItem] {
        guard schedule.hasDueDate, !schedule.isCompleted else { return [] }
        let minutes = max(0, durationMinutes)
        let days = schedule.isAllDay ? max(1, minutes / 1440) : 0
        // Was vorher begonnen hat und noch läuft, zählt mit.
        let lead = schedule.isAllDay ? days - 1 : (minutes + 1439) / 1440
        let search = DateInterval(start: calendar.adding(.day, value: -lead, to: interval.start), end: interval.end)
        let limit = calendar.dayDistance(from: search.start, to: search.end) + 2
        return schedule.occurrences(in: search, now: now, calendar: calendar, limit: limit).compactMap { date in
            let start = schedule.isAllDay ? calendar.startOfDay(for: date) : date
            let end = schedule.isAllDay ? calendar.adding(.day, value: days, to: start) : date.addingTimeInterval(TimeInterval(minutes) * 60)
            guard start >= interval.start || end > interval.start else { return nil }
            return AgendaItem(source: .entry(id), title: title, start: start, end: end, isAllDay: schedule.isAllDay)
        }
    }

    /// Die Tage mit ihren Terminen, aufsteigend und ohne leere. Mehrtägiges steht an jedem Tag oder, mit `once`,
    /// nur am ersten, der in den Zeitraum fällt.
    public static func days(_ items: [AgendaItem], in interval: DateInterval, once: Bool = false, calendar: Calendar) -> [AgendaDay] {
        let first = calendar.startOfDay(for: interval.start)
        let last = calendar.startOfDay(for: interval.end)
        var result: [Date: [AgendaSlot]] = [:]
        for item in items {
            let startDay = calendar.startOfDay(for: item.start)
            // Ein Termin bis 0 Uhr steht nicht auch noch am Folgetag.
            let endDay = item.end > item.start ? calendar.startOfDay(for: item.end.addingTimeInterval(-1)) : startDay
            var day = max(startDay, first)
            while day <= min(endDay, last) {
                result[day, default: []].append(AgendaSlot(
                    item: item, day: day, time: time(of: item, on: day, startDay: startDay, endDay: endDay),
                    lastDay: endDay > startDay ? endDay : nil
                ))
                if once { break }
                day = calendar.startOfDay(for: calendar.adding(.day, value: 1, to: day))
            }
        }
        return result.map { AgendaDay(date: $0.key, slots: $0.value.sorted(by: precedes)) }.sorted { $0.date < $1.date }
    }

    private static func time(of item: AgendaItem, on day: Date, startDay: Date, endDay: Date) -> AgendaTime {
        if item.isAllDay { return .allDay }
        if day == startDay { return .from(item.start, to: item.end > item.start && endDay == startDay ? item.end : nil) }
        return day == endDay ? .until(item.end) : .allDay
    }

    private static func precedes(_ lhs: AgendaSlot, _ rhs: AgendaSlot) -> Bool {
        if lhs.rank != rhs.rank { return lhs.rank < rhs.rank }
        if lhs.item.start != rhs.item.start { return lhs.item.start < rhs.item.start }
        return lhs.item.title.localizedCaseInsensitiveCompare(rhs.item.title) == .orderedAscending
    }
}
