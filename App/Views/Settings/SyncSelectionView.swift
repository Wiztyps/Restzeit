import RestzeitCore
import SwiftData
import SwiftUI

/// Beim Abschalten: Was soll mit den übernommenen Einträgen passieren?
struct MirrorSwitchOff: Identifiable {
    /// `nil` = alles.
    var info: CalendarImportService.CalendarInfo?
    var kind: MirrorKind = .event
    var mode: MirrorMode?
    var count: Int
    var id: String { info?.id ?? "alles" }
}

extension View {
    /// Fragt nach, bevor etwas getrennt wird, von dem Einträge in der App stehen. `perform` erfährt, ob sie weg sollen.
    func confirmsRemoval(_ choice: Binding<MirrorSwitchOff?>, perform: @escaping (MirrorSwitchOff, Bool) -> Void) -> some View {
        confirmationDialog(
            L("Übernommene Einträge entfernen?", "Remove the added entries?"),
            isPresented: Binding(get: { choice.wrappedValue != nil }, set: { if !$0 { choice.wrappedValue = nil } }),
            titleVisibility: .visible,
            presenting: choice.wrappedValue
        ) { selected in
            Button(L("Aus \(AppInfo.name) entfernen", "Remove from \(AppInfo.name)"), role: .destructive) {
                perform(selected, true)
                choice.wrappedValue = nil
            }
            Button(L("Behalten", "Keep")) {
                perform(selected, false)
                choice.wrappedValue = nil
            }
        } message: { selected in
            Text(L("\(AppText.entries(selected.count)) kamen von dort. In Kalender und Erinnerungen bleibt alles, wie es ist.",
                   "\(AppText.entries(selected.count)) came from there. Everything stays as it is in Calendar and Reminders."))
        }
    }
}

/// Einzelne Kalender und Erinnerungslisten verbinden oder trennen.
///
/// Anders als beim Ausblenden (`ListSettingsView`) hört der Abgleich dabei wirklich auf.
struct SyncSelectionView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CalendarImportService.self) private var access
    @Environment(MirrorService.self) private var mirror
    @State private var switchingOff: MirrorSwitchOff?

    var body: some View {
        Form {
            Group {
                calendarSection
                remindersSection
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(mirror.isAutomatic ? L("Einzelne Kalender", "Single calendars") : L("Einzeln auswählen", "Choose individually"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { access.refreshStatus() }
        .onChange(of: scenePhase) { access.refreshStatus() }
        .confirmsRemoval($switchingOff) { choice, removing in
            guard let info = choice.info else { return }
            mirror.setMode(choice.mode, for: info, kind: choice.kind, removingImported: removing, context: context)
        }
    }

    /// Schaltet um oder fragt vorher nach, wenn Einträge aus diesem Kalender in der App stehen.
    private func change(_ info: CalendarImportService.CalendarInfo, kind: MirrorKind, to mode: MirrorMode?) {
        let count = mirror.importedCount(from: info.id)
        if mode != .mirror && count > 0 {
            switchingOff = MirrorSwitchOff(info: info, kind: kind, mode: mode, count: count)
        } else {
            mirror.setMode(mode, for: info, kind: kind, context: context)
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
                        Text(L("„Verbunden“ macht aus Terminen Einträge mit Countdown und gleicht sie ab. „Nur im Kalender“ zeigt sie dort an, ohne Einträge anzulegen. Abgehakte Termine bekommen im Kalender ein ✓ vor den Titel, weil iOS dort kein Abhaken kennt. Bei Terminen mit Teilnehmern bleibt das Häkchen nur hier.",
                               "“Connected” turns events into entries with a countdown and keeps them in sync. “Calendar only” displays them there without creating entries. Events you check off get a ✓ before their title, because iOS has no checkmark for events. For events with invitees, the checkmark stays here only."))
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
                choice(nil, L("Getrennt", "Disconnected"), info: info, current: mode)
                choice(.show, L("Nur im Kalender", "Calendar only"), info: info, current: mode)
                choice(.mirror, L("Verbunden", "Connected"), info: info, current: mode)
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
        case nil: return L("Getrennt", "Disconnected")
        case .show: return L("Nur im Kalender", "Calendar only")
        case .mirror: return L("Verbunden", "Connected")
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
