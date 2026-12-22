import Foundation
import RestzeitCore
import UserNotifications

/// Einstellungen für Mitteilungen. App und Teilen-Funktion lesen dieselben Werte.
enum ReminderDefaults {
    enum Key {
        static let hour = "reminderHour"
        static let minute = "reminderMinute"
        static let offsetsAllDay = "defaultOffsetsAllDay"
        static let offsetsTimed = "defaultOffsetsTimed"
        static let overdueNudges = "overdueNudges"
        static let dailySummary = "dailySummary"
        static let summaryHour = "summaryHour"
        static let summaryMinute = "summaryMinute"
    }

    /// Voreinstellung, solange nichts anderes gewählt ist. Gilt je Prozess, also in jeder Erweiterung einmal anmelden.
    static let registered: [String: Any] = [
        Key.hour: 9,
        Key.minute: 0,
        Key.offsetsAllDay: "0,1440",
        Key.offsetsTimed: "0,60",
        Key.overdueNudges: true,
        Key.dailySummary: false,
        Key.summaryHour: 8,
        Key.summaryMinute: 0
    ]

    private static var defaults: UserDefaults { AppGroup.defaults }

    static var settings: ReminderSettings {
        ReminderSettings(
            defaultHour: defaults.integer(forKey: Key.hour),
            defaultMinute: defaults.integer(forKey: Key.minute),
            overdueNudges: defaults.bool(forKey: Key.overdueNudges),
            dailySummary: defaults.bool(forKey: Key.dailySummary),
            summaryHour: defaults.integer(forKey: Key.summaryHour),
            summaryMinute: defaults.integer(forKey: Key.summaryMinute),
            maxNotifications: 60
        )
    }

    /// Vorlaufzeiten für neue Einträge (Minuten vor dem Termin).
    static func offsets(isAllDay: Bool) -> [Int] {
        decode(defaults.string(forKey: isAllDay ? Key.offsetsAllDay : Key.offsetsTimed) ?? "")
    }

    static func decode(_ text: String) -> [Int] {
        text.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }.sorted()
    }

    static func encode(_ offsets: [Int]) -> String {
        Set(offsets).sorted().map(String.init).joined(separator: ",")
    }
}

/// Kennungen für Mitteilungen (nicht an einen Actor gebunden).
enum NotificationIDs {
    static let taskCategory = "RZ_TASK"
    static let eventCategory = "RZ_EVENT"
    static let completeAction = "RZ_COMPLETE"
    static let snoozeAction = "RZ_SNOOZE"
    static let itemIDKey = "itemID"
}

/// Macht aus geplanten Erinnerungen Mitteilungen für iOS.
enum NotificationRequests {
    static func dateComponents(for date: Date) -> DateComponents {
        AppFormat.calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    }

    static func make(for planned: PlannedNotification) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = planned.title
        content.body = planned.body
        content.sound = .default
        content.categoryIdentifier = planned.isTask && planned.kind != .summary
            ? NotificationIDs.taskCategory
            : NotificationIDs.eventCategory
        if let itemID = planned.itemID {
            content.userInfo = [NotificationIDs.itemIDKey: itemID.uuidString]
            content.threadIdentifier = itemID.uuidString
        } else {
            content.threadIdentifier = "summary"
        }
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents(for: planned.fireDate), repeats: false)
        return UNNotificationRequest(identifier: planned.id, content: content, trigger: trigger)
    }

    /// Plant die Mitteilungen eines geteilten Eintrags sofort, noch bevor die App ihn übernimmt.
    /// Die Kennungen sind dieselben, die später die App vergibt, es entsteht also nichts doppelt.
    static func schedule(_ entry: InboxEntry) async {
        guard entry.parsed.date != nil else { return }
        let item = ReminderInputItem(
            id: entry.id, title: entry.parsed.title, schedule: entry.parsed.schedule(createdAt: entry.createdAt),
            offsetsMinutes: ReminderDefaults.offsets(isAllDay: entry.parsed.isAllDay)
        )
        var settings = ReminderDefaults.settings
        settings.dailySummary = false
        let plan = ReminderPlanner.plan(items: [item], settings: settings, now: .now, calendar: AppFormat.calendar, locale: AppFormat.locale)
        for planned in plan.prefix(4) {
            try? await UNUserNotificationCenter.current().add(make(for: planned))
        }
    }
}
