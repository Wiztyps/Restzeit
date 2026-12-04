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

    public init(id: UUID, title: String, schedule: ItemSchedule, offsetsMinutes: [Int]) {
        self.id = id
        self.title = title
        self.schedule = schedule
        self.offsetsMinutes = offsetsMinutes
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

    public static let allDay: [Preset] = [
        Preset(minutes: 0, label: "Am Tag selbst"),
        Preset(minutes: 1 * 1440, label: "1 Tag vorher"),
        Preset(minutes: 2 * 1440, label: "2 Tage vorher"),
        Preset(minutes: 3 * 1440, label: "3 Tage vorher"),
        Preset(minutes: 7 * 1440, label: "1 Woche vorher"),
        Preset(minutes: 14 * 1440, label: "2 Wochen vorher"),
        Preset(minutes: 30 * 1440, label: "30 Tage vorher")
    ]

    public static let timed: [Preset] = [
        Preset(minutes: 0, label: "Zum Termin"),
        Preset(minutes: 15, label: "15 Minuten vorher"),
        Preset(minutes: 60, label: "1 Stunde vorher"),
        Preset(minutes: 1440, label: "1 Tag vorher"),
        Preset(minutes: 2 * 1440, label: "2 Tage vorher"),
        Preset(minutes: 7 * 1440, label: "1 Woche vorher")
    ]

    public static func label(for minutes: Int, isAllDay: Bool) -> String {
        let presets = isAllDay ? allDay : timed
        if let preset = presets.first(where: { $0.minutes == minutes }) { return preset.label }
        if minutes % 1440 == 0 { return "\(GermanText.days(minutes / 1440)) vorher" }
        return "\(minutes) Minuten vorher"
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

        for item in items where !item.schedule.isCompleted {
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
                    ? "Seit gestern überfällig – noch offen."
                    : "Seit \(overdueDays) Tagen überfällig – noch offen."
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
        let suffix = isTask ? " fällig" : ""
        if isAllDay {
            switch days {
            case ..<1: return isTask ? "Heute fällig" : "Heute ist es so weit"
            case 1: return "Morgen\(suffix) (\(dates.short(occurrence)))"
            default: return "In \(days) Tagen\(suffix) (\(dates.short(occurrence)))"
            }
        }
        let minutes = Int(occurrence.timeIntervalSince(fire) / 60)
        if minutes <= 0 { return isTask ? "Jetzt fällig" : "Jetzt" }
        if minutes < 60 { return "In \(minutes) Min.\(suffix)" }
        switch days {
        case ..<1: return "Heute um \(dates.time(occurrence))\(suffix)"
        case 1: return "Morgen um \(dates.time(occurrence))\(suffix)"
        default: return "In \(days) Tagen\(suffix) (\(dates.short(occurrence)), \(dates.time(occurrence)))"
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
            for item in items where !item.schedule.isCompleted {
                let schedule = item.schedule
                if schedule.kind == .task && schedule.dueDate < day {
                    overdueTitles.append(item.title)
                } else if !schedule.occurrences(in: interval, now: now, calendar: calendar, limit: 1).isEmpty {
                    dueTitles.append(item.title)
                }
            }
            guard !dueTitles.isEmpty || !overdueTitles.isEmpty else { continue }

            var parts: [String] = []
            if !dueTitles.isEmpty { parts.append("Heute: \(shortList(dueTitles))") }
            if !overdueTitles.isEmpty { parts.append("Überfällig: \(shortList(overdueTitles))") }
            let total = dueTitles.count + overdueTitles.count
            result.append(PlannedNotification(
                id: "rz.summary.\(Int(day.timeIntervalSince1970))",
                itemID: nil,
                fireDate: fire,
                title: total == 1 ? "1 Eintrag steht an" : "\(total) Einträge stehen an",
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
