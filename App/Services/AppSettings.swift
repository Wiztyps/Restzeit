import Foundation
import RestzeitCore

/// Schlüssel der gespeicherten Einstellungen (App-Group-Defaults, damit Widgets mitlesen können).
enum SettingsKey {
    static let countdownStyle = "countdownStyle"
    static let reminderHour = "reminderHour"
    static let reminderMinute = "reminderMinute"
    static let defaultOffsetsAllDay = "defaultOffsetsAllDay"
    static let defaultOffsetsTimed = "defaultOffsetsTimed"
    static let overdueNudges = "overdueNudges"
    static let dailySummary = "dailySummary"
    static let summaryHour = "summaryHour"
    static let summaryMinute = "summaryMinute"
    static let badgeEnabled = "badgeEnabled"
    static let hasOnboarded = "hasOnboarded"
    static let showCompleted = "showCompleted"
    static let autoBackupEnabled = "autoBackupEnabled"
    static let autoBackupInterval = "autoBackupInterval"
    static let autoBackupBookmark = "autoBackupBookmark"
    static let autoBackupFolderName = "autoBackupFolderName"
    static let lastAutoBackup = "lastAutoBackup"
    static let selectedCalendarIDs = "selectedCalendarIDs"
    static let selectedReminderListIDs = "selectedReminderListIDs"
    static let lastICSURL = "lastICSURL"
}

enum AppSettings {
    static var defaults: UserDefaults { AppGroup.defaults }

    static func registerDefaults() {
        defaults.register(defaults: [
            SettingsKey.countdownStyle: CountdownStyle.days.rawValue,
            SettingsKey.reminderHour: 9,
            SettingsKey.reminderMinute: 0,
            SettingsKey.defaultOffsetsAllDay: "0,1440",
            SettingsKey.defaultOffsetsTimed: "0,60",
            SettingsKey.overdueNudges: true,
            SettingsKey.dailySummary: false,
            SettingsKey.summaryHour: 8,
            SettingsKey.summaryMinute: 0,
            SettingsKey.badgeEnabled: true,
            SettingsKey.showCompleted: false,
            SettingsKey.autoBackupEnabled: false,
            SettingsKey.autoBackupInterval: AutoBackupInterval.daily.rawValue
        ])
    }

    static var reminderSettings: ReminderSettings {
        ReminderSettings(
            defaultHour: defaults.integer(forKey: SettingsKey.reminderHour),
            defaultMinute: defaults.integer(forKey: SettingsKey.reminderMinute),
            overdueNudges: defaults.bool(forKey: SettingsKey.overdueNudges),
            dailySummary: defaults.bool(forKey: SettingsKey.dailySummary),
            summaryHour: defaults.integer(forKey: SettingsKey.summaryHour),
            summaryMinute: defaults.integer(forKey: SettingsKey.summaryMinute),
            maxNotifications: 60
        )
    }

    static var badgeEnabled: Bool { defaults.bool(forKey: SettingsKey.badgeEnabled) }

    /// Standard-Erinnerungen für neue Einträge (Minuten vor dem Termin).
    static func defaultOffsets(isAllDay: Bool) -> [Int] {
        let key = isAllDay ? SettingsKey.defaultOffsetsAllDay : SettingsKey.defaultOffsetsTimed
        return decodeOffsets(defaults.string(forKey: key) ?? "")
    }

    static func setDefaultOffsets(_ offsets: [Int], isAllDay: Bool) {
        let key = isAllDay ? SettingsKey.defaultOffsetsAllDay : SettingsKey.defaultOffsetsTimed
        defaults.set(encodeOffsets(offsets), forKey: key)
    }

    static func decodeOffsets(_ text: String) -> [Int] {
        text.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }.sorted()
    }

    static func encodeOffsets(_ offsets: [Int]) -> String {
        Set(offsets).sorted().map(String.init).joined(separator: ",")
    }

    static func stringSet(forKey key: String) -> Set<String> {
        Set((defaults.string(forKey: key) ?? "").split(separator: "\n").map(String.init))
    }

    static func setStringSet(_ values: Set<String>, forKey key: String) {
        defaults.set(values.sorted().joined(separator: "\n"), forKey: key)
    }
}

enum AutoBackupInterval: String, CaseIterable, Identifiable {
    case daily
    case weekly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: return "Täglich"
        case .weekly: return "Wöchentlich"
        }
    }

    var seconds: TimeInterval {
        switch self {
        case .daily: return 20 * 3600
        case .weekly: return 6.5 * 24 * 3600
        }
    }
}

enum AppInfo {
    static var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }
}

/// Öffentliche Seiten zur App. Apple verlangt den Link zur Datenschutzerklärung auch in der App
/// (Richtlinie 5.1.1) und eine einfache Kontaktmöglichkeit (Richtlinie 1.5). Die Seiten liegen im
/// Zweig `gh-pages` dieses Repositorys und kommen über GitHub Pages (docs/Launch-Anleitung.md, Phase 7).
enum AppLinks {
    static let privacy = URL(string: "https://wiztyps.github.io/Restzeit/datenschutz.html")!
    static let support = URL(string: "https://wiztyps.github.io/Restzeit/support.html")!
}
