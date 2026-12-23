import ActivityKit
import RestzeitCore
import SwiftUI
import UIKit
import UserNotifications

/// Mitteilungen: Erlaubnis, Uhrzeit, Vorschläge für neue Einträge, Countdown auf dem Sperrbildschirm.
struct ReminderSettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(MirrorService.self) private var mirror

    @AppStorage(SettingsKey.reminderHour, store: AppGroup.defaults) private var reminderHour = 9
    @AppStorage(SettingsKey.reminderMinute, store: AppGroup.defaults) private var reminderMinute = 0
    @AppStorage(SettingsKey.overdueNudges, store: AppGroup.defaults) private var overdueNudges = true
    @AppStorage(SettingsKey.dailySummary, store: AppGroup.defaults) private var dailySummary = false
    @AppStorage(SettingsKey.summaryHour, store: AppGroup.defaults) private var summaryHour = 8
    @AppStorage(SettingsKey.summaryMinute, store: AppGroup.defaults) private var summaryMinute = 0
    @AppStorage(SettingsKey.badgeEnabled, store: AppGroup.defaults) private var badgeEnabled = true
    @AppStorage(SettingsKey.mirrorReminders, store: AppGroup.defaults) private var alsoNotify = false
    @AppStorage(SettingsKey.countdownScope, store: AppGroup.defaults) private var countdownScope = CountdownScope.notified.rawValue
    @AppStorage(SettingsKey.defaultOffsetsAllDay, store: AppGroup.defaults) private var allDayOffsetsRaw = "0,1440"
    @AppStorage(SettingsKey.defaultOffsetsTimed, store: AppGroup.defaults) private var timedOffsetsRaw = "0,60"

    @State private var status: UNAuthorizationStatus = .notDetermined
    @State private var allowsActivities = true

    var body: some View {
        Form {
            Group {
                Section { permissionRow }
                Section {
                    DatePicker(L("Uhrzeit", "Time"), selection: timeBinding(hour: $reminderHour, minute: $reminderMinute), displayedComponents: .hourAndMinute)
                    NavigationLink {
                        ReminderOffsetsView(offsets: offsetsBinding($allDayOffsetsRaw), isAllDay: true)
                    } label: {
                        LabeledContent(L("Ganztägige Termine", "All-day dates")) {
                            Text(ReminderPresets.summary(for: AppSettings.decodeOffsets(allDayOffsetsRaw), isAllDay: true))
                                .lineLimit(2)
                        }
                    }
                    NavigationLink {
                        ReminderOffsetsView(offsets: offsetsBinding($timedOffsetsRaw), isAllDay: false)
                    } label: {
                        LabeledContent(L("Termine mit Uhrzeit", "Dates with a time")) {
                            Text(ReminderPresets.summary(for: AppSettings.decodeOffsets(timedOffsetsRaw), isAllDay: false))
                                .lineLimit(2)
                        }
                    }
                } header: {
                    SectionTitle(title: L("Vorschlag für neue Einträge", "Suggested for new entries"))
                } footer: {
                    Text(L("Die Uhrzeit gilt für ganztägige Termine. Pro Eintrag kannst du beides ändern.",
                           "The time applies to all-day dates. You can change both for each entry."))
                }
                if !mirror.links.isEmpty {
                    Section {
                        Toggle(L("Auch in \(AppInfo.name) erinnern", "Also notify in \(AppInfo.name)"), isOn: $alsoNotify)
                    } header: {
                        SectionTitle(title: L("Einträge aus Kalender und Erinnerungen", "Entries from Calendar and Reminders"))
                    } footer: {
                        Text(L("""
                        Aus: Nur Kalender und Erinnerungen melden sich, so wie du es dort eingestellt hast.
                        An: \(AppInfo.name) erinnert zusätzlich, manchmal doppelt.
                        Gilt für neue Einträge von dort. An deine eigenen erinnert \(AppInfo.name) immer.
                        """, """
                        Off: Only Calendar and Reminders notify you, the way you set it up there.
                        On: \(AppInfo.name) notifies you as well, so some may arrive twice.
                        Applies to new entries from there. \(AppInfo.name) always notifies you about your own.
                        """))
                    }
                }
                Section {
                    Picker("Countdown", selection: $countdownScope.animation()) {
                        ForEach(CountdownScope.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    if countdownScope != CountdownScope.off.rawValue && !allowsActivities {
                        Button(L("Live-Aktivitäten in iOS erlauben", "Allow Live Activities in iOS"), action: openSystemSettings)
                    }
                } header: {
                    SectionTitle(title: L("Sperrbildschirm", "Lock Screen"))
                } footer: {
                    Text([LiveCountdown.summary, L("Es läuft immer nur einer. „Alle Termine“ nimmt auch die aus verbundenen Kalendern.",
                                                   "Only one runs at a time. “All dates” includes those from connected calendars.")].joined(separator: " "))
                }
                Section {
                    Toggle(L("Überfälliges täglich melden", "Daily nudge when overdue"), isOn: $overdueNudges)
                    Toggle(L("Tagesübersicht", "Daily summary"), isOn: $dailySummary.animation())
                    if dailySummary {
                        DatePicker(L("Uhrzeit der Übersicht", "Summary time"), selection: timeBinding(hour: $summaryHour, minute: $summaryMinute), displayedComponents: .hourAndMinute)
                    }
                    Toggle(L("Zahl am App-Symbol", "Badge on the app icon"), isOn: $badgeEnabled)
                } footer: {
                    Text(L("Die Zahl zählt überfällige und heute fällige Aufgaben. iOS erlaubt höchstens 64 geplante Mitteilungen, \(AppInfo.name) plant immer die nächsten.",
                           "The badge counts overdue tasks and tasks due today. iOS allows at most 64 scheduled notifications; \(AppInfo.name) always schedules the next ones."))
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Mitteilungen", "Notifications"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await refreshStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refreshStatus() } }
        }
        .onChange(of: settingsSignature) { DataCoordinator.shared.dataChanged() }
    }

    @ViewBuilder
    private var permissionRow: some View {
        switch status {
        case .authorized, .provisional, .ephemeral:
            Label(L("Mitteilungen sind erlaubt", "Notifications are allowed"), systemImage: "checkmark.circle.fill")
                .foregroundStyle(theme.good)
        case .denied:
            Label(L("Mitteilungen sind ausgeschaltet", "Notifications are turned off"), systemImage: "bell.slash.fill")
                .foregroundStyle(theme.over)
            Button(L("In den iOS-Einstellungen erlauben", "Allow in iOS Settings"), action: openSystemSettings)
        default:
            Button {
                Task {
                    await NotificationService.shared.requestAuthorization()
                    await refreshStatus()
                    DataCoordinator.shared.dataChanged()
                }
            } label: {
                Label(L("Mitteilungen erlauben", "Allow notifications"), systemImage: "bell.badge")
            }
        }
    }

    private var settingsSignature: String {
        "\(reminderHour):\(reminderMinute)|\(overdueNudges)|\(dailySummary)|\(summaryHour):\(summaryMinute)|\(badgeEnabled)|\(countdownScope)"
    }

    private func refreshStatus() async {
        allowsActivities = ActivityAuthorizationInfo().areActivitiesEnabled
        status = await NotificationService.shared.authorizationStatus()
    }

    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }

    private func timeBinding(hour: Binding<Int>, minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { AppFormat.calendar.date(on: .now, hour: hour.wrappedValue, minute: minute.wrappedValue) },
            set: { date in
                let components = AppFormat.calendar.dateComponents([.hour, .minute], from: date)
                hour.wrappedValue = components.hour ?? 9
                minute.wrappedValue = components.minute ?? 0
            }
        )
    }

    private func offsetsBinding(_ raw: Binding<String>) -> Binding<[Int]> {
        Binding(
            get: { AppSettings.decodeOffsets(raw.wrappedValue) },
            set: { raw.wrappedValue = AppSettings.encodeOffsets($0) }
        )
    }
}
