import CoreGraphics
import EventKit
import Foundation
import Observation
import RestzeitCore

/// Liest Termine und Erinnerungen über EventKit.
///
/// EventKit sieht alle Kalender, die in iOS eingerichtet sind – iCloud, Google, Outlook/Exchange,
/// Yahoo und andere CalDAV-Konten. Dadurch braucht die App keine eigenen Logins oder API-Schlüssel.
@MainActor
@Observable
final class CalendarImportService {
    static let shared = CalendarImportService()

    /// Erst bei Bedarf: Das Öffnen der Kalenderdatenbank würde sonst den App-Start bremsen.
    @ObservationIgnored private(set) lazy var store = EKEventStore()
    private(set) var eventStatus: EKAuthorizationStatus = .notDetermined
    private(set) var reminderStatus: EKAuthorizationStatus = .notDetermined

    var hasEventAccess: Bool { eventStatus == .fullAccess }
    var hasReminderAccess: Bool { reminderStatus == .fullAccess }

    func refreshStatus() {
        eventStatus = EKEventStore.authorizationStatus(for: .event)
        reminderStatus = EKEventStore.authorizationStatus(for: .reminder)
    }

    func requestEventAccess() async {
        _ = try? await store.requestFullAccessToEvents()
        store.reset()
        refreshStatus()
    }

    func requestReminderAccess() async {
        _ = try? await store.requestFullAccessToReminders()
        store.reset()
        refreshStatus()
    }

    // MARK: Kalender

    struct CalendarInfo: Identifiable, Hashable {
        let id: String
        let title: String
        let sourceTitle: String
        let colorHex: String?
        /// Abos, Feiertage und Geburtstage lassen sich nicht ändern.
        let isWritable: Bool
    }

    func calendars(for type: EKEntityType) -> [CalendarInfo] {
        store.calendars(for: type)
            .map {
                CalendarInfo(
                    id: $0.calendarIdentifier,
                    title: $0.title,
                    sourceTitle: $0.source?.title ?? L("Sonstige", "Other"),
                    colorHex: $0.cgColor.flatMap(Self.hex),
                    isWritable: $0.allowsContentModifications
                )
            }
            .sorted { ($0.sourceTitle, $0.title) < ($1.sourceTitle, $1.title) }
    }

    /// Termine der nächsten `days` Tage; Serien erscheinen nur einmal.
    func eventCandidates(calendarIDs: Set<String>, days: Int, now: Date = .now) -> [ImportCandidate] {
        let selected = store.calendars(for: .event).filter { calendarIDs.contains($0.calendarIdentifier) }
        guard !selected.isEmpty else { return [] }
        let calendar = AppFormat.calendar
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: max(1, days), to: start) ?? start
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: selected)

        var seen = Set<String>()
        var result: [ImportCandidate] = []
        for event in store.events(matching: predicate).sorted(by: { $0.startDate < $1.startDate }) {
            let external = event.calendarItemExternalIdentifier ?? event.calendarItemIdentifier
            let identifier = "ek:\(external)"
            guard seen.insert(identifier).inserted else { continue }
            result.append(candidate(from: event, identifier: identifier, now: now, calendar: calendar))
        }
        return result
    }

    private func candidate(from event: EKEvent, identifier: String, now: Date, calendar: Calendar) -> ImportCandidate {
        let isAllDay = event.isAllDay
        let occurrence: Date = isAllDay ? calendar.noon(of: event.startDate) : event.startDate
        var anchor = occurrence
        var rule = RepeatRule.once
        var complex = false

        if let recurrence = event.recurrenceRules?.first, let unit = Self.unit(for: recurrence.frequency) {
            rule = RepeatRule(mode: .fixed, interval: recurrence.interval, unit: unit)
            complex = Self.isComplex(recurrence, start: occurrence, calendar: calendar)
            // Serienbeginn ermitteln (z. B. Geburtsjahr bei Geburtstagen).
            if let master = store.calendarItem(withIdentifier: event.calendarItemIdentifier) as? EKEvent,
               let masterStart = master.startDate {
                anchor = isAllDay ? calendar.noon(of: masterStart) : masterStart
            }
        }

        return ImportCandidate(
            id: identifier,
            title: (event.title ?? "").isEmpty ? L("Ohne Titel", "Untitled") : (event.title ?? ""),
            notes: event.notes,
            location: event.location,
            anchorDate: anchor,
            nextDate: occurrence,
            isAllDay: isAllDay,
            rule: rule,
            hasComplexRecurrence: complex,
            sourceName: event.calendar?.title ?? L("Kalender", "Calendar"),
            colorHex: event.calendar?.cgColor.flatMap(Self.hex),
            suggestedKind: .event
        )
    }

    // MARK: Erinnerungen

    func reminderCandidates(listIDs: Set<String>, now: Date = .now) async -> [ImportCandidate] {
        let lists = store.calendars(for: .reminder).filter { listIDs.contains($0.calendarIdentifier) }
        guard !lists.isEmpty else { return [] }
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: lists)
        let reminders: [EKReminder] = await withCheckedContinuation { continuation in
            _ = store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: reminders ?? [])
            }
        }
        let calendar = AppFormat.calendar
        var result: [ImportCandidate] = []
        for reminder in reminders {
            guard let components = reminder.dueDateComponents,
                  let rawDate = calendar.date(from: components) else { continue }
            let isAllDay = components.hour == nil
            let due = isAllDay ? calendar.noon(of: rawDate) : rawDate
            var rule = RepeatRule.once
            if let recurrence = reminder.recurrenceRules?.first, let unit = Self.unit(for: recurrence.frequency) {
                rule = RepeatRule(mode: .fixed, interval: recurrence.interval, unit: unit)
            }
            let external = reminder.calendarItemExternalIdentifier ?? reminder.calendarItemIdentifier
            result.append(ImportCandidate(
                id: "ekr:\(external)",
                title: (reminder.title ?? "").isEmpty ? L("Ohne Titel", "Untitled") : (reminder.title ?? ""),
                notes: reminder.notes,
                location: nil,
                anchorDate: due,
                nextDate: due,
                isAllDay: isAllDay,
                rule: rule,
                hasComplexRecurrence: false,
                sourceName: reminder.calendar?.title ?? L("Erinnerungen", "Reminders"),
                colorHex: reminder.calendar?.cgColor.flatMap(Self.hex),
                suggestedKind: .task
            ))
        }
        return result.sorted { $0.nextDate < $1.nextDate }
    }

    // MARK: Hilfen

    nonisolated static func unit(for frequency: EKRecurrenceFrequency) -> IntervalUnit? {
        switch frequency {
        case .daily: return .day
        case .weekly: return .week
        case .monthly: return .month
        case .yearly: return .year
        @unknown default: return nil
        }
    }

    /// Rhythmen wie „jeden 2. Dienstag“, „Mo, Mi und Fr“ oder Serien mit Ende kann Restzeit nicht selbst
    /// weiterrechnen. Ihre Termine kommen immer aus dem Kalender.
    nonisolated static func isComplex(_ rule: EKRecurrenceRule, start: Date, calendar: Calendar) -> Bool {
        if rule.recurrenceEnd != nil { return true }
        let weekdays = rule.daysOfTheWeek ?? []
        if weekdays.count > 1 || weekdays.contains(where: { $0.weekNumber != 0 }) { return true }
        if let weekday = weekdays.first {
            guard rule.frequency == .weekly else { return true }
            if weekday.dayOfTheWeek.rawValue != calendar.component(.weekday, from: start) { return true }
        }
        let days = rule.daysOfTheMonth ?? []
        if days.count > 1 { return true }
        if let day = days.first, day.intValue != calendar.component(.day, from: start) { return true }
        return (rule.setPositions?.isEmpty == false)
            || (rule.weeksOfTheYear?.isEmpty == false)
            || (rule.daysOfTheYear?.isEmpty == false)
            || (rule.monthsOfTheYear?.count ?? 0) > 1
    }

    nonisolated static func hex(_ color: CGColor) -> String? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.converted(to: space, intent: .defaultIntent, options: nil),
              let components = converted.components, components.count >= 3 else { return nil }
        func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", channel(components[0]), channel(components[1]), channel(components[2]))
    }
}
