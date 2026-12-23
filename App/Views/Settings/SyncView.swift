import RestzeitCore
import SwiftData
import SwiftUI
import UIKit

/// Verbindung mit Kalender und Erinnerungen: ein Schalter für alles. Einzelnes verbinden oder trennen lässt sich
/// auf einer eigenen Seite, denn nach dem Verbinden braucht man das kaum noch.
struct SyncView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CalendarImportService.self) private var access
    @Environment(MirrorService.self) private var mirror

    @AppStorage(SettingsKey.mirrorDays, store: AppGroup.defaults) private var days = 180

    @State private var isConnecting = false
    @State private var wasDenied = false
    @State private var switchingOff: MirrorSwitchOff?

    var body: some View {
        Form {
            Group {
                automaticSection
                if mirror.isConfigured { statusSection }
                optionsSection
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Kalender und Erinnerungen", "Calendar and Reminders"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { access.refreshStatus() }
        .onChange(of: scenePhase) { access.refreshStatus() }
        .onChange(of: days) { DataCoordinator.shared.dataChanged() }
        .confirmsRemoval($switchingOff) { _, removing in
            mirror.disconnectEverything(removingImported: removing, context: context)
        }
    }

    // MARK: Automatik

    private var automaticSection: some View {
        Section {
            HStack(spacing: 12) {
                Toggle(isOn: automaticBinding) {
                    SettingsText(L("Automatisch verbinden", "Connect automatically"),
                                 detail: L("Immer auf demselben Stand, in beide Richtungen", "Always up to date, both ways"))
                }
                .disabled(isConnecting)
                if isConnecting { ProgressView() }
            }
            if wasDenied || (mirror.isAutomatic && !(access.hasEventAccess && access.hasReminderAccess)) {
                MissingAccess(missesEvents: !access.hasEventAccess, missesReminders: !access.hasReminderAccess)
            }
        } footer: {
            Text(L("Deine Aufgaben stehen auch in Erinnerungen und deine Ereignisse im Kalender, jeweils unter „\(AppInfo.name)“. Der Apple Kalender zeigt beides an. Neue Termine und Erinnerungen von dort erscheinen hier von selbst.",
                   "Your tasks also appear in Reminders and your events in Calendar, both under “\(AppInfo.name)”. Apple's Calendar shows both. New events and reminders from there appear here by themselves."))
        }
    }

    private var automaticBinding: Binding<Bool> {
        Binding(
            get: { MainActor.assumeIsolated { mirror.isAutomatic || isConnecting } },
            set: { isOn in
                MainActor.assumeIsolated {
                    if isOn { connect() } else { askBeforeDisconnecting() }
                }
            }
        )
    }

    private func connect() {
        isConnecting = true
        Task {
            wasDenied = !(await mirror.connectEverything(context: context))
            isConnecting = false
        }
    }

    private func askBeforeDisconnecting() {
        let count = mirror.importedCount()
        if count > 0 {
            switchingOff = MirrorSwitchOff(count: count)
        } else {
            mirror.disconnectEverything(removingImported: false, context: context)
        }
    }

    // MARK: Stand

    private var statusSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Zuletzt abgeglichen", "Last synced"))
                    Text(mirror.lastSync.map { AppFormat.listDate($0, isAllDay: false) } ?? L("Noch nicht", "Not yet"))
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                }
                Spacer()
                if mirror.isSyncing {
                    ProgressView()
                } else {
                    Button(L("Jetzt abgleichen", "Sync now")) {
                        Task { await mirror.sync(context: context, refreshingAccounts: true) }
                    }
                    .buttonStyle(.borderless)
                }
            }
            if let error = mirror.lastError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(theme.over)
            }
            if mirror.isHomeMissing {
                Button(L("„\(AppInfo.name)“ neu anlegen", "Create “\(AppInfo.name)” again")) {
                    Task { await mirror.recreateHomes(context: context) }
                }
                .disabled(mirror.isSyncing)
            }
        } footer: {
            Text(L("Aktualisiert wird von selbst: beim Öffnen, bei jeder Änderung und von Zeit zu Zeit im Hintergrund. Den Zeitpunkt im Hintergrund bestimmt iOS.",
                   "Updates happen by themselves: when you open the app, on every change and from time to time in the background. iOS decides when that is."))
        }
    }

    // MARK: Weiteres

    private var optionsSection: some View {
        Section {
            if !mirror.links.isEmpty {
                Picker(L("Zeitraum", "Time span"), selection: $days) {
                    Text(L("30 Tage voraus", "30 days ahead")).tag(30)
                    Text(L("3 Monate voraus", "3 months ahead")).tag(90)
                    Text(L("6 Monate voraus", "6 months ahead")).tag(180)
                    Text(L("1 Jahr voraus", "1 year ahead")).tag(365)
                }
            }
            NavigationLink(value: SettingsRoute.syncSelection) {
                if mirror.isAutomatic {
                    SettingsText(L("Einzelne Kalender trennen", "Disconnect single calendars"),
                                 detail: L("Selten nötig, zum Ausblenden reicht „Listen“", "Rarely needed; to hide one, use “Lists”"))
                } else {
                    SettingsText(L("Einzeln auswählen", "Choose individually"),
                                 detail: L("Nur bestimmte Kalender und Erinnerungslisten", "Only certain calendars and reminder lists"))
                }
            }
        } footer: {
            if !mirror.links.isEmpty {
                Text(L("Der Zeitraum gilt für übernommene Termine und für die Tage im Kalender. Abgelaufene Termine aus anderen Kalendern verschwinden am nächsten Tag aus \(AppInfo.name), im Kalender bleiben sie stehen.",
                       "The time span applies to included events and to the days in the calendar. Past events from other calendars disappear from \(AppInfo.name) the next day; they stay in your calendar."))
            }
        }
    }
}

/// Weg zu den iOS-Einstellungen, wenn ein Zugriff fehlt.
struct MissingAccess: View {
    @Environment(\.theme) private var theme
    @Environment(\.openURL) private var openURL
    var missesEvents = true
    var missesReminders = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(message)
                .font(.footnote)
                .foregroundStyle(theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button(L("iOS-Einstellungen öffnen", "Open iOS Settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.borderless)
        }
    }

    private var message: String {
        switch (missesEvents, missesReminders) {
        case (true, false):
            return L("Der Zugriff auf den Kalender fehlt. Erlaube dort „Voller Zugriff“.", "Access to Calendar is missing. Choose “Full Access” there.")
        case (false, true):
            return L("Der Zugriff auf Erinnerungen fehlt. Deine Aufgaben stehen so lange mit im Kalender.",
                     "Access to Reminders is missing. Until then, your tasks are kept in the calendar.")
        default:
            return L("\(AppInfo.name) hat keinen Zugriff auf Kalender und Erinnerungen. Erlaube dort jeweils den vollen Zugriff.",
                     "\(AppInfo.name) has no access to Calendar and Reminders. Allow full access for both there.")
        }
    }
}
