import Foundation
import RestzeitCore
import SwiftUI

/// Schlüssel der gespeicherten Einstellungen (App-Group-Defaults, damit Widgets mitlesen können).
/// Sprache, Farbthema und Restzeit-Darstellung stehen in `SharedKey`, Mitteilungen in `ReminderDefaults`.
enum SettingsKey {
    static let countdownStyle = SharedKey.countdownStyle
    static let reminderHour = ReminderDefaults.Key.hour
    static let reminderMinute = ReminderDefaults.Key.minute
    static let defaultOffsetsAllDay = ReminderDefaults.Key.offsetsAllDay
    static let defaultOffsetsTimed = ReminderDefaults.Key.offsetsTimed
    static let overdueNudges = ReminderDefaults.Key.overdueNudges
    static let dailySummary = ReminderDefaults.Key.dailySummary
    static let summaryHour = ReminderDefaults.Key.summaryHour
    static let summaryMinute = ReminderDefaults.Key.summaryMinute
    static let badgeEnabled = "badgeEnabled"
    static let hasOnboarded = "hasOnboarded"
    /// Version, deren Neuigkeiten schon zu sehen waren (`News.version`).
    static let newsSeen = "newsSeen"
    static let showCompleted = "showCompleted"
    static let autoBackupEnabled = "autoBackupEnabled"
    static let autoBackupInterval = "autoBackupInterval"
    static let autoBackupBookmark = "autoBackupBookmark"
    static let autoBackupFolderName = "autoBackupFolderName"
    static let lastAutoBackup = "lastAutoBackup"
    static let selectedCalendarIDs = "selectedCalendarIDs"
    static let selectedReminderListIDs = "selectedReminderListIDs"
    static let lastICSURL = "lastICSURL"

    // Ab Version 1.1
    static let appearance = "appearance"
    /// Gewähltes App-Symbol und ob es die Farben des Themas annimmt.
    static let iconDesign = "iconDesign"
    static let iconBeforeHannah = "iconBeforeHannah"
    static let matchIcon = "matchIcon"
    /// Umschalter Privat/Arbeit in der Übersicht.
    static let workspacesEnabled = SharedKey.workspacesEnabled
    static let workspace = SharedKey.workspace
    /// Im Bereich Arbeit nur Arbeitstage zählen, und welche Feiertage dabei wegfallen (`HolidayRegion`).
    static let countsWorkdays = "countsWorkdays"
    static let holidayRegion = "holidayRegion"
    /// Vom iOS-Fokus vorgegebener Bereich und der Stand davor (`FocusSpace`).
    static let focusWorkspace = "focusWorkspace"
    static let workspaceBeforeFocus = "workspaceBeforeFocus"
    /// Countdown auf dem Sperrbildschirm: für welche Termine (`CountdownScope`), und welche schon zu sehen waren.
    static let countdownScope = "countdownScope"
    static let shownCountdowns = "shownCountdowns"
    /// Ansicht, mit der die Übersicht startet.
    static let startMode = "startMode"
    /// Ausgeblendete Listen und Kalender (`HiddenLists`).
    static let hiddenLists = "hiddenLists"
    /// Dasselbe für Kalender, die nur angezeigt werden. Betrifft allein den Kalender der App.
    static let hiddenCalendars = "hiddenCalendars"
    /// Aus heißt: Die Übersicht zeigt nur Aufgaben, Ereignisse stehen nur im Kalender der App.
    static let eventsInOverview = "eventsInOverview"
    /// Beim Öffnen sofort ein Schreibfeld zeigen.
    static let quickEntryOnLaunch = "quickEntryOnLaunch"
    /// Das Schreibfeld nach dem Hinzufügen offen lassen, für den nächsten Eintrag. Sonst schließt es sich.
    static let quickEntryStaysOpen = "quickEntryStaysOpen"
    /// Verbundene Kalender und Erinnerungslisten (gilt nur für dieses Gerät).
    static let mirrorLinks = "mirrorLinks"
    /// Auch für abgeglichene Einträge Mitteilungen planen (sonst meldet sich nur Kalender bzw. Erinnerungen).
    static let mirrorReminders = "mirrorReminders"
    /// Alles von selbst verbinden, und was davon ausgenommen ist.
    static let mirrorAutomatic = "mirrorAutomatic"
    static let mirrorOff = "mirrorOff"
    /// Das Angebot zum Verbinden kam schon einmal.
    static let connectOffered = "connectOffered"
    /// So viele Tage im Voraus werden Kalendertermine übernommen, und so weit reicht die Tagesliste im Kalender.
    static let mirrorDays = "mirrorDays"
    /// Verstecktes: gefunden und regelbar.
    static let hannahUnlocked = "hannahUnlocked"
    static let rewardRules = "rewardRules"
}

enum AppSettings {
    static var defaults: UserDefaults { AppGroup.defaults }

    static func registerDefaults() {
        defaults.register(defaults: ReminderDefaults.registered)
        defaults.register(defaults: [
            SettingsKey.countdownStyle: CountdownStyle.days.rawValue,
            SettingsKey.badgeEnabled: true,
            SettingsKey.showCompleted: false,
            SettingsKey.autoBackupEnabled: false,
            SettingsKey.autoBackupInterval: AutoBackupInterval.daily.rawValue,
            SettingsKey.appearance: AppearanceChoice.system.rawValue,
            SettingsKey.iconDesign: AppIconDesign.treppe.rawValue,
            SettingsKey.matchIcon: true,
            SettingsKey.startMode: OverviewMode.all.rawValue,
            SettingsKey.eventsInOverview: true,
            SettingsKey.mirrorReminders: false,
            SettingsKey.mirrorDays: 180,
            SettingsKey.countdownScope: CountdownScope.notified.rawValue
        ])
    }

    static var reminderSettings: ReminderSettings { ReminderDefaults.settings }

    static var badgeEnabled: Bool { defaults.bool(forKey: SettingsKey.badgeEnabled) }

    /// Standard-Erinnerungen für neue Einträge (Minuten vor dem Termin).
    static func defaultOffsets(isAllDay: Bool) -> [Int] { ReminderDefaults.offsets(isAllDay: isAllDay) }

    static func decodeOffsets(_ text: String) -> [Int] { ReminderDefaults.decode(text) }

    static func encodeOffsets(_ offsets: [Int]) -> String { ReminderDefaults.encode(offsets) }

    static func stringSet(forKey key: String) -> Set<String> {
        Set((defaults.string(forKey: key) ?? "").split(separator: "\n").map(String.init))
    }

    static func setStringSet(_ values: Set<String>, forKey key: String) {
        defaults.set(values.sorted().joined(separator: "\n"), forKey: key)
    }

    // MARK: Ab Version 1.1

    /// Im Spielmodus gibt es keinen Umschalter, deshalb gilt die Trennung dort nicht. Sonst fehlten Einträge ohne ersichtlichen Grund.
    static var workspacesEnabled: Bool { !hannahActive && defaults.bool(forKey: SettingsKey.workspacesEnabled) }

    /// Gewählter Bereich; ohne Umschalter immer Privat.
    static var workspace: Workspace {
        guard workspacesEnabled else { return .personal }
        return Workspace(rawValue: defaults.string(forKey: SettingsKey.workspace) ?? "") ?? .personal
    }

    /// Feiertage für das Zählen von Arbeitstagen im Bereich Arbeit, `nil` wenn dort Kalendertage gelten.
    static var workdays: HolidayRegion? {
        guard workspacesEnabled, defaults.bool(forKey: SettingsKey.countsWorkdays) else { return nil }
        return holidayRegion(raw: defaults.string(forKey: SettingsKey.holidayRegion) ?? "")
    }

    /// Ohne eigene Auswahl passend zur Region des iPhones.
    static func holidayRegion(raw: String) -> HolidayRegion {
        HolidayRegion(rawValue: raw) ?? .suggested(forRegion: Locale.current.region?.identifier)
    }

    static var countdownScope: CountdownScope {
        CountdownScope(rawValue: defaults.string(forKey: SettingsKey.countdownScope) ?? "") ?? .notified
    }

    static var hannahActive: Bool { defaults.bool(forKey: SharedKey.hannahActive) }

    static var hiddenLists: HiddenLists { HiddenLists(raw: defaults.string(forKey: SettingsKey.hiddenLists) ?? "") }

    static var eventsInOverview: Bool { defaults.bool(forKey: SettingsKey.eventsInOverview) }

    static var rewardRules: RewardRules {
        get { RewardRules.decode(defaults.string(forKey: SettingsKey.rewardRules) ?? "") }
        set { defaults.set(newValue.encoded, forKey: SettingsKey.rewardRules) }
    }
}

/// Hell oder dunkel.
/// Für welche Termine der Countdown auf dem Sperrbildschirm läuft.
enum CountdownScope: String, CaseIterable, Identifiable {
    case off
    /// Nur, wo auch eine Mitteilung gesetzt ist.
    case notified
    /// Auch Termine aus verbundenen Kalendern und Listen.
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return L("Aus", "Off")
        case .notified: return L("Mit Mitteilung", "With a notification")
        case .all: return L("Alle Termine", "All dates")
        }
    }
}

enum AppearanceChoice: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L("System", "System")
        case .light: return L("Hell", "Light")
        case .dark: return L("Dunkel", "Dark")
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Ansichten der Übersicht.
enum OverviewMode: String, CaseIterable, Identifiable {
    /// Alle Aufgaben und Ereignisse, nach Dringlichkeit in Abschnitte geteilt.
    case all
    /// Kacheln und eigene Listen, wie in der Erinnerungen-App.
    case lists

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return L("Alles", "All")
        case .lists: return L("Listen", "Lists")
        }
    }
}

extension HiddenLists {
    /// Ohne Auswahl gar nicht erst nach der Liste fragen, das spart beim Start viele Zugriffe auf die Datenbank.
    func hides(_ item: CountdownItem) -> Bool { !isEmpty && contains(item.category?.id) }
}

extension Workspace {
    var title: String {
        switch self {
        case .personal: return L("Privat", "Personal")
        case .work: return L("Arbeit", "Work")
        }
    }

    /// Text für die Zuordnung einer Liste.
    static func title(raw: String) -> String {
        if raw == bothRaw { return L("Beides", "Both") }
        return (Workspace(rawValue: raw) ?? .personal).title
    }
}

enum AutoBackupInterval: String, CaseIterable, Identifiable {
    case afterChange
    case daily
    case weekly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .afterChange: return L("Nach jeder Änderung", "After every change")
        case .daily: return L("Täglich", "Daily")
        case .weekly: return L("Wöchentlich", "Weekly")
        }
    }

    var seconds: TimeInterval {
        switch self {
        // Mehrere Änderungen kurz hintereinander ergeben eine gemeinsame Sicherung.
        case .afterChange: return 5 * 60
        case .daily: return 20 * 3600
        case .weekly: return 6.5 * 24 * 3600
        }
    }
}

enum AppInfo {
    /// Name der App. So heißen auch der eigene Kalender und die eigene Erinnerungsliste.
    static let name = AppName.current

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
