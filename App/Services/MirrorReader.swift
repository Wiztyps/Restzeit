import EventKit
import Foundation
import RestzeitCore

/// Liest Kalender und Erinnerungen abseits der Oberfläche und übersetzt sie in Werte,
/// mit denen die Abgleichslogik (`MirrorPlanner`) rechnet.
enum MirrorReader {
    /// `EKEventStore` darf aus mehreren Threads lesen, ist aber nicht als `Sendable` markiert.
    struct StoreBox: @unchecked Sendable {
        let store: EKEventStore
    }

    struct Request: Sendable {
        var reminderLists: [String]
        var calendars: [String]
        var days: Int
        /// Bereits verknüpfte Einträge: Kennung → Kennung auf diesem Gerät.
        var known: [String: String?]
        var now: Date
        var calendar: Calendar
    }

    struct Item: Sendable {
        var remote: MirrorRemote
        var deviceID: String
        /// Zeitpunkt des Abhakens in den Erinnerungen.
        var completedAt: Date?
    }

    struct Result: Sendable {
        var items: [Item] = []
        var missing: Set<String> = []
        /// Der Server hat die Kennung geändert: alt → neu.
        var renamed: [String: String] = [:]
    }

    static func read(_ request: Request, box: StoreBox) async -> Result {
        var result = Result()
        var found = Set<String>()
        for item in await reminders(request, box: box) where found.insert(item.remote.key).inserted {
            result.items.append(item)
        }
        for item in events(request, box: box) where found.insert(item.remote.key).inserted {
            result.items.append(item)
        }
        // Verknüpfte Einträge, die nicht dabei waren: erledigt, außerhalb des Zeitraums, umbenannt oder gelöscht?
        for (key, deviceID) in request.known where !found.contains(key) {
            guard let kind = MirrorKey.kind(of: key) else { continue }
            let externalID = MirrorKey.externalID(of: key)
            let matches = box.store.calendarItems(withExternalIdentifier: externalID)
            if let item = matches.lazy.compactMap({ convert($0, kind: kind, request: request) }).first {
                result.items.append(item)
            } else if let deviceID, let moved = box.store.calendarItem(withIdentifier: deviceID),
                      let item = convert(moved, kind: kind, request: request) {
                result.renamed[key] = item.remote.key
                if found.insert(item.remote.key).inserted { result.items.append(item) }
            } else {
                result.missing.insert(key)
            }
        }
        return result
    }

    private static func convert(_ item: EKCalendarItem, kind: MirrorKind, request: Request) -> Item? {
        switch kind {
        case .reminder: return (item as? EKReminder).flatMap { reminder($0, calendar: request.calendar) }
        case .event:
            guard let event = item as? EKEvent, event.status != .canceled else { return nil }
            return self.event(event, calendar: request.calendar)
        }
    }

    // MARK: Erinnerungen

    private static func reminders(_ request: Request, box: StoreBox) async -> [Item] {
        let lists = box.store.calendars(for: .reminder).filter { request.reminderLists.contains($0.calendarIdentifier) }
        guard !lists.isEmpty else { return [] }
        let predicate = box.store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: lists)
        let calendar = request.calendar
        return await withCheckedContinuation { continuation in
            _ = box.store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: (reminders ?? []).compactMap { reminder($0, calendar: calendar) })
            }
        }
    }

    private static func reminder(_ reminder: EKReminder, calendar: Calendar) -> Item? {
        guard let list = reminder.calendar else { return nil }
        var due: Date?
        var isAllDay = true
        if let components = reminder.dueDateComponents, let date = calendar.date(from: components) {
            isAllDay = components.hour == nil
            due = isAllDay ? calendar.noon(of: date) : date
        }
        let series = series(reminder.recurrenceRules, start: due, calendar: calendar)
        let externalID = reminder.calendarItemExternalIdentifier ?? reminder.calendarItemIdentifier
        let fields = MirrorFields(
            title: title(reminder.title),
            notes: reminder.notes ?? "",
            link: reminder.url?.absoluteString ?? "",
            dueDate: due,
            isAllDay: isAllDay,
            rule: series.rule,
            priority: ItemPriority(eventKitValue: reminder.priority),
            isCompleted: reminder.isCompleted
        )
        return Item(
            remote: MirrorRemote(
                key: MirrorKey.make(.reminder, externalID: externalID),
                containerID: list.calendarIdentifier,
                kind: .reminder,
                fields: fields,
                modifiedAt: reminder.lastModifiedDate ?? reminder.creationDate,
                isComplexSeries: series.isComplex,
                isWritable: list.allowsContentModifications
            ),
            deviceID: reminder.calendarItemIdentifier,
            completedAt: reminder.completionDate
        )
    }

    // MARK: Termine

    private static func events(_ request: Request, box: StoreBox) -> [Item] {
        let calendars = box.store.calendars(for: .event).filter { request.calendars.contains($0.calendarIdentifier) }
        guard !calendars.isEmpty else { return [] }
        let start = request.calendar.startOfDay(for: request.now)
        let end = request.calendar.date(byAdding: .day, value: max(1, request.days), to: start) ?? start
        let predicate = box.store.predicateForEvents(withStart: start, end: end, calendars: calendars)
        // Von einer Serie zählt nur das nächste Vorkommen.
        var seen = Set<String>()
        return box.store.events(matching: predicate)
            .filter { $0.status != .canceled && ($0.isAllDay || $0.endDate >= request.now) }
            .sorted { $0.startDate < $1.startDate }
            .compactMap { event($0, calendar: request.calendar) }
            .filter { seen.insert($0.remote.key).inserted }
    }

    private static func event(_ event: EKEvent, calendar: Calendar) -> Item? {
        guard let source = event.calendar, let start = event.startDate, let end = event.endDate else { return nil }
        let due = event.isAllDay ? calendar.noon(of: start) : start
        let series = series(event.recurrenceRules, start: due, calendar: calendar)
        let mark = CalendarCheckmark.split(title(event.title))
        let externalID = event.calendarItemExternalIdentifier ?? event.calendarItemIdentifier
        let isOwn = event.organizer.map(\.isCurrentUser) ?? true
        let fields = MirrorFields(
            title: mark.title,
            notes: event.notes ?? "",
            location: event.location ?? "",
            link: event.url?.absoluteString ?? "",
            dueDate: due,
            isAllDay: event.isAllDay,
            durationMinutes: duration(from: start, to: end, isAllDay: event.isAllDay, calendar: calendar),
            rule: series.rule,
            isCompleted: mark.isCompleted
        )
        return Item(
            remote: MirrorRemote(
                key: MirrorKey.make(.event, externalID: externalID),
                containerID: source.calendarIdentifier,
                kind: .event,
                fields: fields,
                modifiedAt: event.lastModifiedDate ?? event.creationDate,
                isComplexSeries: series.isComplex,
                // Einladungen anderer lassen sich nicht ändern, auch wenn der Kalender beschreibbar ist.
                isWritable: source.allowsContentModifications && isOwn
            ),
            deviceID: event.calendarItemIdentifier
        )
    }

    // MARK: Hilfen

    static func duration(from start: Date, to end: Date, isAllDay: Bool, calendar: Calendar) -> Int {
        guard isAllDay else { return max(0, Int(end.timeIntervalSince(start) / 60)) }
        let days = calendar.dayDistance(from: start, to: end.addingTimeInterval(-1)) + 1
        return days > 1 ? days * 1440 : 0
    }

    private static func title(_ text: String?) -> String {
        let trimmed = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? L("Ohne Titel", "Untitled") : trimmed
    }

    private static func series(_ rules: [EKRecurrenceRule]?, start: Date?, calendar: Calendar) -> (rule: RepeatRule, isComplex: Bool) {
        guard let start, let recurrence = rules?.first, let unit = CalendarImportService.unit(for: recurrence.frequency) else {
            return (.once, false)
        }
        if CalendarImportService.isComplex(recurrence, start: start, calendar: calendar) { return (.once, true) }
        return (RepeatRule(mode: .fixed, interval: max(1, recurrence.interval), unit: unit), false)
    }
}

/// Termine, die nur im Monatskalender der App erscheinen: aus Kalendern mit „Nur anzeigen“ und solche, die in den
/// verbundenen Kalendern vergangen oder noch weit weg sind.
struct OverlayEvent: Identifiable, Sendable, Hashable {
    let id: String
    /// Kennung wie bei verknüpften Einträgen, damit nichts doppelt erscheint.
    let key: String
    let title: String
    let calendarTitle: String
    let colorHex: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let location: String
}

enum OverlayReader {
    static func events(calendarIDs: Set<String>, interval: DateInterval, box: MirrorReader.StoreBox) -> [OverlayEvent] {
        let calendars = box.store.calendars(for: .event).filter { calendarIDs.contains($0.calendarIdentifier) }
        guard !calendars.isEmpty else { return [] }
        let predicate = box.store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        return box.store.events(matching: predicate).filter { $0.status != .canceled }.compactMap { event in
            guard let start = event.startDate, let end = event.endDate, let calendar = event.calendar else { return nil }
            return OverlayEvent(
                id: "\(event.calendarItemIdentifier)-\(start.timeIntervalSince1970)",
                key: MirrorKey.make(.event, externalID: event.calendarItemExternalIdentifier ?? event.calendarItemIdentifier),
                title: (event.title ?? "").isEmpty ? L("Ohne Titel", "Untitled") : (event.title ?? ""),
                calendarTitle: calendar.title,
                colorHex: calendar.cgColor.flatMap(CalendarImportService.hex) ?? "#5F6875",
                start: start, end: end, isAllDay: event.isAllDay, location: event.location ?? ""
            )
        }
        .sorted { ($0.start, $0.title) < ($1.start, $1.title) }
    }
}
