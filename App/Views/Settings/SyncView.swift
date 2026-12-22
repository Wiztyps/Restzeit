import RestzeitCore
import SwiftData
import SwiftUI
import UIKit

/// Auswahl der Kalender und Erinnerungslisten für den Abgleich.
struct SyncView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CalendarImportService.self) private var access
    @Environment(MirrorService.self) private var mirror

    @AppStorage(SettingsKey.mirrorReminders, store: AppGroup.defaults) private var alsoNotify = false
    @AppStorage(SettingsKey.mirrorDays, store: AppGroup.defaults) private var days = 180

    var body: some View {
        Form {
            Group {
                Section {
                    Text(L("Verbundene Listen bleiben auf beiden Seiten gleich: Was du hier anlegst, änderst oder abhakst, ändert sich auch in Kalender und Erinnerungen, und umgekehrt.",
                           "Connected lists stay the same on both sides: whatever you add, change or check off here also changes in Calendar and Reminders, and the other way round."))
                        .font(.subheadline)
                        .foregroundStyle(theme.ink)
                }
                if mirror.isConfigured { statusSection }
                remindersSection
                calendarSection
                if mirror.links.contains(where: { $0.kind == .event }) || mirror.isConfigured { optionsSection }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Kalender und Erinnerungen", "Calendar and Reminders"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { access.refreshStatus() }
        .onChange(of: scenePhase) { access.refreshStatus() }
        .onChange(of: days) { DataCoordinator.shared.dataChanged() }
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
                        Task { await mirror.sync(context: context) }
                    }
                    .buttonStyle(.borderless)
                }
            }
            if let error = mirror.lastError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(theme.over)
            }
        } footer: {
            Text(L("Abgeglichen wird beim Öffnen der App, sofort bei Änderungen, solange sie offen ist, und gelegentlich im Hintergrund. Den Zeitpunkt im Hintergrund bestimmt iOS.",
                   "Syncing happens when you open the app, immediately on changes while it is open, and occasionally in the background. iOS decides when that is."))
        }
    }

    // MARK: Erinnerungen

    @ViewBuilder
    private var remindersSection: some View {
        Section {
            if access.hasReminderAccess {
                let lists = access.calendars(for: .reminder)
                if lists.isEmpty { Text(L("Keine Listen gefunden.", "No lists found.")).foregroundStyle(theme.ink2) }
                ForEach(lists) { info in
                    Toggle(isOn: reminderBinding(info)) { ContainerLabel(info: info) }
                }
            } else {
                AccessRow(isDenied: access.reminderStatus != .notDetermined, title: L("Zugriff auf Erinnerungen erlauben", "Allow access to Reminders")) {
                    await access.requestReminderAccess()
                }
            }
        } header: {
            SectionTitle(title: L("Erinnerungen", "Reminders"))
        } footer: {
            if access.hasReminderAccess {
                Text(L("Jede eingeschaltete Liste erscheint in Restzeit als eigene Liste.", "Every list you turn on appears as its own list in Restzeit."))
            }
        }
    }

    private func reminderBinding(_ info: CalendarImportService.CalendarInfo) -> Binding<Bool> {
        let mirror = self.mirror
        let context = self.context
        return Binding(
            get: { MainActor.assumeIsolated { mirror.link(for: info.id)?.mode == .mirror } },
            set: { isOn in
                MainActor.assumeIsolated { mirror.setMode(isOn ? .mirror : nil, for: info, kind: .reminder, context: context) }
            }
        )
    }

    // MARK: Kalender

    @ViewBuilder
    private var calendarSection: some View {
        if access.hasEventAccess {
            let calendars = access.calendars(for: .event)
            let groups = Dictionary(grouping: calendars, by: \.sourceTitle).sorted { $0.key < $1.key }
            ForEach(groups, id: \.key) { group in
                Section {
                    ForEach(group.value) { calendarRow($0) }
                } header: {
                    SectionTitle(title: L("Kalender", "Calendars") + " · " + group.key)
                } footer: {
                    if group.key == groups.last?.key {
                        Text(L("„Nur anzeigen“ blendet Termine im Kalender der App ein, ohne Einträge anzulegen. „Abgleichen“ macht aus ihnen Einträge mit Restzeit. Abgehakte Termine bekommen im Kalender ein ✓ vor den Titel, weil iOS dort kein Abhaken kennt.",
                               "“Show only” displays events in the app's calendar without creating entries. “Sync” turns them into entries with a countdown. Events you check off get a ✓ before their title, because iOS has no checkmark for events."))
                    }
                }
            }
        } else {
            Section {
                AccessRow(isDenied: access.eventStatus != .notDetermined, title: L("Zugriff auf Kalender erlauben", "Allow access to Calendar")) {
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
            mirror.setMode(mode, for: info, kind: .event, context: context)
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
            Picker(L("Termine übernehmen", "Include events"), selection: $days) {
                Text(L("30 Tage voraus", "30 days ahead")).tag(30)
                Text(L("3 Monate voraus", "3 months ahead")).tag(90)
                Text(L("6 Monate voraus", "6 months ahead")).tag(180)
                Text(L("1 Jahr voraus", "1 year ahead")).tag(365)
            }
            Toggle(isOn: $alsoNotify) {
                SettingsText(L("Zusätzlich von Restzeit erinnern lassen", "Also let Restzeit notify me"),
                             detail: L("Aus heißt: Kalender und Erinnerungen melden sich selbst.", "Off means: Calendar and Reminders notify you themselves."))
            }
        } footer: {
            Text(L("Gilt für neu übernommene Einträge. Abgelaufene Kalendertermine verschwinden am nächsten Tag aus Restzeit, im Kalender bleiben sie stehen.",
                   "Applies to newly added entries. Past calendar events disappear from Restzeit the next day; they stay in your calendar."))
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

/// Bittet um Zugriff oder führt zu den iOS-Einstellungen, falls er abgelehnt wurde.
private struct AccessRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.openURL) private var openURL
    let isDenied: Bool
    let title: String
    let request: () async -> Void

    var body: some View {
        if isDenied {
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Restzeit hat keinen Zugriff. Für den Abgleich braucht die App den vollen Zugriff.",
                       "Restzeit has no access. Syncing requires full access."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                Button(L("iOS-Einstellungen öffnen", "Open iOS Settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        } else {
            Button(title) { Task { await request() } }
        }
    }
}
