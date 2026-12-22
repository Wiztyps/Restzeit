import Foundation

/// Einstellungen für Mitteilungen.
public struct ReminderSettings: Sendable, Equatable {
    /// Uhrzeit für Erinnerungen an ganztägige Einträge.
    public var defaultHour: Int
    public var defaultMinute: Int
    /// Am Tag nach Fälligkeit an offene Aufgaben erinnern.
    public var overdueNudges: Bool
    /// Tägliche Übersicht (heute fällig + überfällig).
    public var dailySummary: Bool
    public var summaryHour: Int
    public var summaryMinute: Int
    /// iOS erlaubt maximal 64 geplante Mitteilungen pro App.
    public var maxNotifications: Int

    public init(
        defaultHour: Int = 9, defaultMinute: Int = 0, overdueNudges: Bool = true,
        dailySummary: Bool = false, summaryHour: Int = 8, summaryMinute: Int = 0, maxNotifications: Int = 60
    ) {
        self.defaultHour = defaultHour
        self.defaultMinute = defaultMinute
        self.overdueNudges = overdueNudges
        self.dailySummary = dailySummary
        self.summaryHour = summaryHour
        self.summaryMinute = summaryMinute
        self.maxNotifications = maxNotifications
    }
}

public struct ReminderInputItem: Sendable {
    public var id: UUID
    public var title: String
    public var schedule: ItemSchedule
    /// Vorlaufzeiten in Minuten vor dem Bezugszeitpunkt (0 = zum Termin bzw. am Tag).
    public var offsetsMinutes: [Int]
    /// In der Übersicht ausgeblendet: erinnert weiter, steht aber nicht in der Tagesübersicht.
    public var isHidden: Bool

    public init(id: UUID, title: String, schedule: ItemSchedule, offsetsMinutes: [Int], isHidden: Bool = false) {
        self.id = id
        self.title = title
        self.schedule = schedule
        self.offsetsMinutes = offsetsMinutes
        self.isHidden = isHidden
    }
}

public struct PlannedNotification: Sendable, Equatable, Identifiable {
    public enum Kind: String, Sendable {
        case reminder, overdue, summary
    }

    public var id: String
    public var itemID: UUID?
    public var fireDate: Date
    public var title: String
    public var body: String
    public var isTask: Bool
    public var kind: Kind

    public init(id: String, itemID: UUID?, fireDate: Date, title: String, body: String, isTask: Bool, kind: Kind) {
        self.id = id
        self.itemID = itemID
        self.fireDate = fireDate
        self.title = title
        self.body = body
        self.isTask = isTask
        self.kind = kind
    }
}

/// Vorschläge für Vorlaufzeiten (in Minuten).
public enum ReminderPresets {
    public struct Preset: Sendable, Identifiable, Hashable {
        public var minutes: Int
        public var label: String
        public var id: Int { minutes }
    }

    public static var allDay: [Preset] {
        [
            Preset(minutes: 0, label: L("Am Tag selbst", "On the day")),
            Preset(minutes: 1 * 1440, label: L("1 Tag vorher", "1 day before")),
            Preset(minutes: 2 * 1440, label: L("2 Tage vorher", "2 days before")),
            Preset(minutes: 3 * 1440, label: L("3 Tage vorher", "3 days before")),
            Preset(minutes: 7 * 1440, label: L("1 Woche vorher", "1 week before")),
            Preset(minutes: 14 * 1440, label: L("2 Wochen vorher", "2 weeks before")),
            Preset(minutes: 30 * 1440, label: L("30 Tage vorher", "30 days before"))
        ]
    }

    public static var timed: [Preset] {
        [
            Preset(minutes: 0, label: L("Zum Termin", "At the time")),
            Preset(minutes: 15, label: L("15 Minuten vorher", "15 minutes before")),
            Preset(minutes: 60, label: L("1 Stunde vorher", "1 hour before")),
            Preset(minutes: 1440, label: L("1 Tag vorher", "1 day before")),
            Preset(minutes: 2 * 1440, label: L("2 Tage vorher", "2 days before")),
            Preset(minutes: 7 * 1440, label: L("1 Woche vorher", "1 week before"))
        ]
    }

    public static func label(for minutes: Int, isAllDay: Bool) -> String {
        let presets = isAllDay ? allDay : timed
        if let preset = presets.first(where: { $0.minutes == minutes }) { return preset.label }
        if minutes % 1440 == 0 {
            let days = AppText.days(minutes / 1440)
            return L("\(days) vorher", "\(days) before")
        }
        return L("\(minutes) Minuten vorher", "\(minutes) minutes before")
    }
}

public enum ReminderPlanner {

    public static func plan(
        items: [ReminderInputItem],
        settings: ReminderSettings,
        now: Date,
        calendar: Calendar,
        locale: Locale = Locale(identifier: "de_DE")
    ) -> [PlannedNotification] {
        let dates = DateText(calendar: calendar, locale: locale)
        var result: [PlannedNotification] = []

        for item in items where !item.schedule.isCompleted && item.schedule.hasDueDate {
            let schedule = item.schedule
            let isTask = schedule.kind == .task

            // Termine, für die erinnert wird.
            var occurrences: [Date]
            if schedule.rollsOverAutomatically {
                occurrences = schedule.upcomingDates(count: 3, now: now, calendar: calendar)
            } else {
                occurrences = [schedule.dueDate]
            }

            for occurrence in occurrences {
                for offset in Set(item.offsetsMinutes).sorted() {
                    let reference = schedule.isAllDay
                        ? calendar.date(on: occurrence, hour: settings.defaultHour, minute: settings.defaultMinute)
                        : occurrence
                    let fire = reference.addingTimeInterval(TimeInterval(-offset * 60))
                    guard fire > now else { continue }
                    result.append(PlannedNotification(
                        id: "rz.\(item.id.uuidString).\(Int(occurrence.timeIntervalSince1970)).\(offset)",
                        itemID: item.id,
                        fireDate: fire,
                        title: item.title,
                        body: reminderBody(occurrence: occurrence, fire: fire, isAllDay: schedule.isAllDay,
                                           isTask: isTask, calendar: calendar, dates: dates),
                        isTask: isTask,
                        kind: .reminder
                    ))
                }
            }

            // Nachhaken bei offenen Aufgaben.
            if isTask && settings.overdueNudges {
                let dueDay = calendar.startOfDay(for: schedule.dueDate)
                let dayAfterDue = calendar.date(byAdding: .day, value: 1, to: dueDay) ?? dueDay
                var nudge = calendar.date(on: dayAfterDue, hour: settings.defaultHour, minute: settings.defaultMinute)
                if nudge <= now {
                    // Bereits überfällig: nächste Gelegenheit zur Standardzeit.
                    let todayAtDefault = calendar.date(on: now, hour: settings.defaultHour, minute: settings.defaultMinute)
                    nudge = todayAtDefault > now
                        ? todayAtDefault
                        : calendar.date(byAdding: .day, value: 1, to: todayAtDefault) ?? todayAtDefault
                }
                let overdueDays = max(1, calendar.dayDistance(from: schedule.dueDate, to: nudge))
                let body = overdueDays == 1
                    ? L("Seit gestern überfällig, noch offen.", "Overdue since yesterday, still open.")
                    : L("Seit \(overdueDays) Tagen überfällig, noch offen.", "\(overdueDays) days overdue, still open.")
                result.append(PlannedNotification(
                    id: "rz.\(item.id.uuidString).overdue",
                    itemID: item.id,
                    fireDate: nudge,
                    title: item.title,
                    body: body,
                    isTask: true,
                    kind: .overdue
                ))
            }
        }

        if settings.dailySummary {
            result.append(contentsOf: summaries(items: items, settings: settings, now: now, calendar: calendar))
        }

        var seen = Set<String>()
        let unique = result.filter { seen.insert($0.id).inserted }
        return Array(unique.sorted { $0.fireDate < $1.fireDate }.prefix(max(0, settings.maxNotifications)))
    }

    static func reminderBody(
        occurrence: Date, fire: Date, isAllDay: Bool, isTask: Bool, calendar: Calendar, dates: DateText
    ) -> String {
        let days = calendar.dayDistance(from: fire, to: occurrence)
        let suffix = isTask ? L(" fällig", " due") : ""
        if isAllDay {
            let day = dates.short(occurrence)
            switch days {
            case ..<1: return isTask ? L("Heute fällig", "Due today") : L("Heute ist es so weit", "Today is the day")
            case 1: return L("Morgen\(suffix) (\(day))", "Tomorrow\(suffix) (\(day))")
            default: return L("In \(days) Tagen\(suffix) (\(day))", "In \(days) days\(suffix) (\(day))")
            }
        }
        let minutes = Int(occurrence.timeIntervalSince(fire) / 60)
        if minutes <= 0 { return isTask ? L("Jetzt fällig", "Due now") : L("Jetzt", "Now") }
        if minutes < 60 { return L("In \(minutes) Min.\(suffix)", "In \(minutes) min\(suffix)") }
        let time = dates.time(occurrence)
        switch days {
        case ..<1: return L("Heute um \(time)\(suffix)", "Today at \(time)\(suffix)")
        case 1: return L("Morgen um \(time)\(suffix)", "Tomorrow at \(time)\(suffix)")
        default:
            let day = dates.short(occurrence)
            return L("In \(days) Tagen\(suffix) (\(day), \(time))", "In \(days) days\(suffix) (\(day), \(time))")
        }
    }

    /// Tägliche Übersichten für die nächsten 7 Tage (Inhalt wird vorab berechnet).
    static func summaries(items: [ReminderInputItem], settings: ReminderSettings, now: Date, calendar: Calendar) -> [PlannedNotification] {
        var result: [PlannedNotification] = []
        let todayStart = calendar.startOfDay(for: now)
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            let fire = calendar.date(on: day, hour: settings.summaryHour, minute: settings.summaryMinute)
            guard fire > now, let dayEnd = calendar.date(byAdding: .day, value: 1, to: day) else { continue }
            let interval = DateInterval(start: day, end: dayEnd.addingTimeInterval(-1))

            var dueTitles: [String] = []
            var overdueTitles: [String] = []
            for item in items where !item.isHidden && !item.schedule.isCompleted && item.schedule.hasDueDate {
                let schedule = item.schedule
                if schedule.kind == .task && schedule.dueDate < day {
                    overdueTitles.append(item.title)
                } else if !schedule.occurrences(in: interval, now: now, calendar: calendar, limit: 1).isEmpty {
                    dueTitles.append(item.title)
                }
            }
            guard !dueTitles.isEmpty || !overdueTitles.isEmpty else { continue }

            var parts: [String] = []
            if !dueTitles.isEmpty { parts.append(L("Heute: ", "Today: ") + shortList(dueTitles)) }
            if !overdueTitles.isEmpty { parts.append(L("Überfällig: ", "Overdue: ") + shortList(overdueTitles)) }
            let total = dueTitles.count + overdueTitles.count
            result.append(PlannedNotification(
                id: "rz.summary.\(Int(day.timeIntervalSince1970))",
                itemID: nil,
                fireDate: fire,
                title: total == 1
                    ? L("1 Eintrag steht an", "1 entry coming up")
                    : L("\(total) Einträge stehen an", "\(total) entries coming up"),
                body: parts.joined(separator: " · "),
                isTask: false,
                kind: .summary
            ))
        }
        return result
    }

    static func shortList(_ titles: [String], max: Int = 3) -> String {
        let shown = titles.prefix(max).joined(separator: ", ")
        return titles.count > max ? "\(shown) +\(titles.count - max)" : shown
    }
}
