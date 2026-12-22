import RestzeitCore
import SwiftData
import SwiftUI
import UIKit

/// Verbindung mit Kalender und Erinnerungen: ein Schalter für alles, darunter die Feinauswahl.
struct SyncView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CalendarImportService.self) private var access
    @Environment(MirrorService.self) private var mirror

    @AppStorage(SettingsKey.mirrorReminders, store: AppGroup.defaults) private var alsoNotify = false
    @AppStorage(SettingsKey.mirrorDays, store: AppGroup.defaults) private var days = 180

    @State private var isConnecting = false
    @State private var wasDenied = false
    @State private var switchingOff: SwitchOff?

    /// Beim Abschalten: Was soll mit den übernommenen Einträgen passieren?
    private struct SwitchOff: Identifiable {
        /// `nil` = alles.
        var info: CalendarImportService.CalendarInfo?
        var kind: MirrorKind = .event
        var mode: MirrorMode?
        var count: Int
        var id: String { info?.id ?? "alles" }
    }

    var body: some View {
        Form {
            Group {
                automaticSection
                if mirror.isConfigured { statusSection }
                remindersSection
                calendarSection
                if !mirror.links.isEmpty { optionsSection }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Kalender und Erinnerungen", "Calendar and Reminders"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { access.refreshStatus() }
        .onChange(of: scenePhase) { access.refreshStatus() }
        .onChange(of: days) { DataCoordinator.shared.dataChanged() }
        .confirmationDialog(
            L("Übernommene Einträge entfernen?", "Remove the added entries?"),
            isPresented: Binding(get: { switchingOff != nil }, set: { if !$0 { switchingOff = nil } }),
            titleVisibility: .visible,
            presenting: switchingOff
        ) { choice in
            Button(L("Aus \(AppInfo.name) entfernen", "Remove from \(AppInfo.name)"), role: .destructive) { switchOff(choice, removing: true) }
            Button(L("Behalten", "Keep")) { switchOff(choice, removing: false) }
        } message: { choice in
            Text(L("\(AppText.entries(choice.count)) kamen von dort. In Kalender und Erinnerungen bleibt alles, wie es ist.",
                   "\(AppText.entries(choice.count)) came from there. Everything stays as it is in Calendar and Reminders."))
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
            switchingOff = SwitchOff(count: count)
        } else {
            mirror.disconnectEverything(removingImported: false, context: context)
        }
    }

    private func switchOff(_ choice: SwitchOff, removing: Bool) {
        if let info = choice.info {
            mirror.setMode(choice.mode, for: info, kind: choice.kind, removingImported: removing, context: context)
        } else {
            mirror.disconnectEverything(removingImported: removing, context: context)
        }
        switchingOff = nil
    }

    /// Schaltet um oder fragt vorher nach, wenn Einträge aus diesem Kalender in Restzeit stehen.
    private func change(_ info: CalendarImportService.CalendarInfo, kind: MirrorKind, to mode: MirrorMode?) {
        let count = mirror.importedCount(from: info.id)
        if mode != .mirror && count > 0 {
            switchingOff = SwitchOff(info: info, kind: kind, mode: mode, count: count)
        } else {
            mirror.setMode(mode, for: info, kind: kind, context: context)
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

    // MARK: Erinnerungen

    @ViewBuilder
    private var remindersSection: some View {
        Section {
            if access.hasReminderAccess {
                let lists = access.calendars(for: .reminder).filter { !mirror.isHome($0.id) }
                if lists.isEmpty { Text(L("Keine Listen gefunden.", "No lists found.")).foregroundStyle(theme.ink2) }
                ForEach(lists) { info in
                    Toggle(isOn: reminderBinding(info)) { ContainerLabel(info: info) }
                }
            } else {
                AccessRow(isDenied: access.reminderStatus != .notDetermined, title: L("Nur Erinnerungen verbinden", "Connect Reminders only")) {
                    await access.requestReminderAccess()
                }
            }
        } header: {
            SectionTitle(title: L("Erinnerungen", "Reminders"))
        } footer: {
            if access.hasReminderAccess {
                Text(L("Jede eingeschaltete Liste erscheint in \(AppInfo.name) als eigene Liste.", "Every list you turn on appears as its own list in \(AppInfo.name)."))
            }
        }
    }

    private func reminderBinding(_ info: CalendarImportService.CalendarInfo) -> Binding<Bool> {
        Binding(
            get: { MainActor.assumeIsolated { mirror.link(for: info.id)?.mode == .mirror } },
            set: { isOn in
                MainActor.assumeIsolated { change(info, kind: .reminder, to: isOn ? .mirror : nil) }
            }
        )
    }

    // MARK: Kalender

    @ViewBuilder
    private var calendarSection: some View {
        if access.hasEventAccess {
            let calendars = access.calendars(for: .event).filter { !mirror.isHome($0.id) }
            let groups = Dictionary(grouping: calendars, by: \.sourceTitle).sorted { $0.key < $1.key }
            ForEach(groups, id: \.key) { group in
                Section {
                    ForEach(group.value) { calendarRow($0) }
                } header: {
                    SectionTitle(title: L("Kalender", "Calendars") + " · " + group.key)
                } footer: {
                    if group.key == groups.last?.key {
                        Text(L("„Nur anzeigen“ blendet Termine im Kalender ein, ohne Einträge anzulegen. „Abgleichen“ macht aus ihnen Einträge mit Countdown. Abgehakte Termine bekommen im Kalender ein ✓ vor den Titel, weil iOS dort kein Abhaken kennt. Bei Terminen mit Teilnehmern bleibt das Häkchen nur hier.",
                               "“Show only” displays events in the calendar without creating entries. “Sync” turns them into entries with a countdown. Events you check off get a ✓ before their title, because iOS has no checkmark for events. For events with invitees, the checkmark stays here only."))
                    }
                }
            }
        } else {
            Section {
                AccessRow(isDenied: access.eventStatus != .notDetermined, title: L("Nur Kalender verbinden", "Connect Calendar only")) {
                    await access.requestEventAccess()
                }
            } header: {
                SectionTitle(title: L("Kalender", "Calendars"))
            }
        }
    }

    private func calendarRow(_ info: CalendarImportService.CalendarInfo) -> some View {
        let mode = mirror.link(for: info.id)?.mode
        return HStack {
            ContainerLabel(info: info)
            Spacer()
            Menu {
                choice(nil, L("Aus", "Off"), info: info, current: mode)
                choice(.show, L("Nur anzeigen", "Show only"), info: info, current: mode)
                choice(.mirror, L("Abgleichen", "Sync"), info: info, current: mode)
            } label: {
                HStack(spacing: 4) {
                    Text(title(of: mode))
                    Image(systemName: "chevron.up.chevron.down").font(.caption2)
                }
                .foregroundStyle(mode == nil ? theme.ink2 : theme.accent)
            }
        }
    }

    private func choice(_ mode: MirrorMode?, _ title: String, info: CalendarImportService.CalendarInfo, current: MirrorMode?) -> some View {
        Button {
            change(info, kind: .event, to: mode)
        } label: {
            if mode == current { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
    }

    private func title(of mode: MirrorMode?) -> String {
        switch mode {
        case nil: return L("Aus", "Off")
        case .show: return L("Nur anzeigen", "Show only")
        case .mirror: return L("Abgleichen", "Sync")
        }
    }

    // MARK: Weiteres

    private var optionsSection: some View {
        Section {
            Picker(L("Zeitraum", "Time span"), selection: $days) {
                Text(L("30 Tage voraus", "30 days ahead")).tag(30)
                Text(L("3 Monate voraus", "3 months ahead")).tag(90)
                Text(L("6 Monate voraus", "6 months ahead")).tag(180)
                Text(L("1 Jahr voraus", "1 year ahead")).tag(365)
            }
            Toggle(isOn: $alsoNotify) {
                SettingsText(L("Auch an Übernommenes erinnern", "Also notify me about added entries"),
                             detail: L("Aus heißt: Das übernehmen Kalender und Erinnerungen.", "Off means: Calendar and Reminders take care of that."))
            }
        } footer: {
            Text(L("Der Zeitraum gilt für übernommene Termine und für die Tage im Kalender. Erinnert wird an neu übernommene Einträge, an deine eigenen erinnert \(AppInfo.name) immer. Abgelaufene Termine aus anderen Kalendern verschwinden am nächsten Tag aus \(AppInfo.name), im Kalender bleiben sie stehen.",
                   "The time span applies to included events and to the days in the calendar. Notifications apply to newly added entries; \(AppInfo.name) always notifies you about your own. Past events from other calendars disappear from \(AppInfo.name) the next day; they stay in your calendar."))
        }
    }
}

private struct ContainerLabel: View {
    @Environment(\.theme) private var theme
    let info: CalendarImportService.CalendarInfo

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: info.colorHex ?? ColorPalette.brandHex))
                .frame(width: 12, height: 12)
            Text(info.title)
                .foregroundStyle(theme.ink)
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

/// Bittet um einen einzelnen Zugriff oder führt zu den iOS-Einstellungen, falls er abgelehnt wurde.
private struct AccessRow: View {
    let isDenied: Bool
    let title: String
    let request: () async -> Void

    var body: some View {
        if isDenied {
            MissingAccess()
        } else {
            Button(title) { Task { await request() } }
        }
    }
}
