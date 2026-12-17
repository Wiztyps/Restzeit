import RestzeitCore
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

struct SettingsScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Query private var items: [CountdownItem]

    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue
    @AppStorage(SettingsKey.showCompleted, store: AppGroup.defaults) private var showCompleted = false

    @State private var showRemoveSamples = false

    private var hasSamples: Bool {
        items.contains { ($0.sourceIdentifier ?? "").hasPrefix(SampleData.sourcePrefix) }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Restzeit anzeigen", selection: $styleRaw) {
                        Text("In Tagen").tag(CountdownStyle.days.rawValue)
                        Text("Jahre, Monate, Tage").tag(CountdownStyle.detailed.rawValue)
                    }
                    Toggle("Erledigte & Archiv anzeigen", isOn: $showCompleted)
                } header: {
                    Text("Darstellung")
                } footer: {
                    Text(styleRaw == CountdownStyle.days.rawValue
                         ? "Beispiel: „In 412 Tagen“"
                         : "Beispiel: „In 1 Jahr, 1 Monat und 16 Tagen“ (ab 30 Tagen)")
                }

                Section {
                    NavigationLink {
                        ReminderSettingsView()
                    } label: {
                        Label("Erinnerungen", systemImage: "bell.badge")
                    }
                    NavigationLink {
                        CategoriesView()
                    } label: {
                        Label("Kategorien", systemImage: "folder")
                    }
                    Button {
                        router.showingImport = true
                    } label: {
                        Label("Aus Kalender importieren", systemImage: "calendar.badge.plus")
                    }
                    NavigationLink {
                        BackupView()
                    } label: {
                        Label("Datensicherung & iCloud", systemImage: "externaldrive.badge.icloud")
                    }
                }

                Section {
                    NavigationLink {
                        WidgetHelpView()
                    } label: {
                        Label("Widgets einrichten", systemImage: "square.grid.2x2")
                    }
                    NavigationLink {
                        AboutView()
                    } label: {
                        Label("Über Restzeit", systemImage: "info.circle")
                    }
                }

                if hasSamples {
                    Section {
                        Button("Beispieleinträge entfernen", role: .destructive) {
                            showRemoveSamples = true
                        }
                    }
                }
            }
            .navigationTitle("Einstellungen")
            .onChange(of: styleRaw) { _, _ in
                Task { await DerivedData.refresh(context: context) }
            }
            .confirmationDialog("Beispieleinträge entfernen?", isPresented: $showRemoveSamples, titleVisibility: .visible) {
                Button("Entfernen", role: .destructive) {
                    SampleData.remove(from: context)
                    toasts.show("Beispieleinträge entfernt", systemImage: "trash.fill")
                }
            } message: {
                Text("Selbst angelegte Einträge und die Kategorien bleiben erhalten.")
            }
        }
    }
}

// MARK: - Erinnerungen

struct ReminderSettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(SettingsKey.reminderHour, store: AppGroup.defaults) private var reminderHour = 9
    @AppStorage(SettingsKey.reminderMinute, store: AppGroup.defaults) private var reminderMinute = 0
    @AppStorage(SettingsKey.overdueNudges, store: AppGroup.defaults) private var overdueNudges = true
    @AppStorage(SettingsKey.dailySummary, store: AppGroup.defaults) private var dailySummary = false
    @AppStorage(SettingsKey.summaryHour, store: AppGroup.defaults) private var summaryHour = 8
    @AppStorage(SettingsKey.summaryMinute, store: AppGroup.defaults) private var summaryMinute = 0
    @AppStorage(SettingsKey.badgeEnabled, store: AppGroup.defaults) private var badgeEnabled = true
    @AppStorage(SettingsKey.defaultOffsetsAllDay, store: AppGroup.defaults) private var allDayOffsetsRaw = "0,1440"
    @AppStorage(SettingsKey.defaultOffsetsTimed, store: AppGroup.defaults) private var timedOffsetsRaw = "0,60"

    @State private var status: UNAuthorizationStatus = .notDetermined

    var body: some View {
        Form {
            Section {
                switch status {
                case .authorized, .provisional, .ephemeral:
                    Label("Mitteilungen sind erlaubt", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                case .denied:
                    Label("Mitteilungen sind ausgeschaltet", systemImage: "bell.slash.fill")
                        .foregroundStyle(.orange)
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Link("In den Einstellungen erlauben", destination: url)
                    }
                default:
                    Button {
                        Task {
                            await NotificationService.shared.requestAuthorization()
                            await refreshStatus()
                            await DerivedData.refresh(context: context)
                        }
                    } label: {
                        Label("Mitteilungen erlauben", systemImage: "bell.badge")
                    }
                }
            }

            Section {
                DatePicker("Uhrzeit", selection: timeBinding(hour: $reminderHour, minute: $reminderMinute), displayedComponents: .hourAndMinute)
                NavigationLink {
                    ReminderOffsetsView(offsets: offsetsBinding($allDayOffsetsRaw), isAllDay: true)
                } label: {
                    LabeledContent("Standard ganztägig") {
                        Text(ReminderPresets.summary(for: AppSettings.decodeOffsets(allDayOffsetsRaw), isAllDay: true))
                            .lineLimit(2)
                    }
                }
                NavigationLink {
                    ReminderOffsetsView(offsets: offsetsBinding($timedOffsetsRaw), isAllDay: false)
                } label: {
                    LabeledContent("Standard mit Uhrzeit") {
                        Text(ReminderPresets.summary(for: AppSettings.decodeOffsets(timedOffsetsRaw), isAllDay: false))
                            .lineLimit(2)
                    }
                }
            } header: {
                Text("Erinnerungen")
            } footer: {
                Text("Die Uhrzeit gilt für ganztägige Termine. Die Standards werden für neue Einträge vorgeschlagen und lassen sich pro Eintrag ändern.")
            }

            Section {
                Toggle("Bei Überfälligkeit täglich erinnern", isOn: $overdueNudges)
                Toggle("Tägliche Übersicht", isOn: $dailySummary)
                if dailySummary {
                    DatePicker("Uhrzeit der Übersicht", selection: timeBinding(hour: $summaryHour, minute: $summaryMinute), displayedComponents: .hourAndMinute)
                }
                Toggle("Zahl am App-Symbol", isOn: $badgeEnabled)
            } footer: {
                Text("Die Zahl am App-Symbol zeigt überfällige und heute fällige Aufgaben. iOS erlaubt höchstens 64 geplante Mitteilungen – Restzeit plant immer die nächsten.")
            }
        }
        .navigationTitle("Erinnerungen")
        .task { await refreshStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refreshStatus() } }
        }
        .onChange(of: settingsSignature) { _, _ in
            Task { await DerivedData.refresh(context: context) }
        }
    }

    private var settingsSignature: String {
        "\(reminderHour):\(reminderMinute)|\(overdueNudges)|\(dailySummary)|\(summaryHour):\(summaryMinute)|\(badgeEnabled)"
    }

    private func refreshStatus() async {
        status = await NotificationService.shared.authorizationStatus()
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

// MARK: - Widgets

struct WidgetHelpView: View {
    var body: some View {
        List {
            Section("Home-Bildschirm") {
                helpRow(1, "Auf dem Home-Bildschirm lange auf eine freie Stelle drücken, bis die Symbole wackeln.")
                helpRow(2, "Oben links auf „Bearbeiten“ → „Widget hinzufügen“ tippen und „Restzeit“ suchen.")
                helpRow(3, "„Countdown“ (ein Eintrag) oder „Anstehend“ (Liste) wählen und Größe aussuchen.")
                helpRow(4, "Zum Anpassen lange auf das Widget drücken → „Widget bearbeiten“: Eintrag, Kategorie oder Art wählen.")
            }
            Section("Sperrbildschirm") {
                helpRow(1, "Sperrbildschirm lange gedrückt halten → „Anpassen“ → „Sperrbildschirm“.")
                helpRow(2, "Auf den Bereich unter der Uhrzeit tippen und Restzeit-Widgets hinzufügen (rund, rechteckig oder als Zeile über der Uhr).")
            }
            Section {
                Text("Aufgaben lassen sich direkt im Widget abhaken. Die Änderung wird beim nächsten Öffnen der App übernommen – inklusive Verlauf und neuer Erinnerungen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !AppGroup.isAvailable {
                    Label("In diesem Build ist keine App Group eingerichtet – Widgets können daher keine Daten anzeigen. Siehe Anleitung (README).", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }
        }
        .navigationTitle("Widgets")
    }

    private func helpRow(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color.brand, in: Circle())
            Text(text)
                .font(.subheadline)
        }
    }
}

// MARK: - Über

struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    ItemIcon(symbol: "hourglass", colorHex: ColorPalette.brandHex, size: 72)
                    Text("Restzeit")
                        .font(.title2.weight(.bold))
                    Text("Version \(AppInfo.version)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section("So funktioniert's") {
                aboutRow("checklist", "Aufgaben", "Werden abgehakt. Was nicht rechtzeitig erledigt ist, bleibt als überfällig stehen, bis du es erledigst.")
                aboutRow("arrow.triangle.2.circlepath", "Ab Erledigung", "Das Intervall beginnt am Tag der Erledigung neu – ideal für Ölwechsel, Filter, Vorsorge.")
                aboutRow("calendar", "Fester Rhythmus", "Termine folgen einem Plan, z. B. immer am 1. des Monats.")
                aboutRow("star.fill", "Ereignisse", "Zählen bis zum Termin herunter und danach hoch („vor 12 Tagen“). Jährliche Ereignisse zählen die Jahre mit.")
            }

            Section("Datenschutz") {
                Text("Restzeit speichert alle Daten auf deinem Gerät und – falls eingerichtet – in deiner privaten iCloud. Es gibt keine Konten, keine Werbung, kein Tracking und keine Analyse-Dienste. Kalenderzugriff wird nur zum Übernehmen von Terminen genutzt.")
                    .font(.footnote)
                Link(destination: AppLinks.privacy) {
                    Label("Datenschutzerklärung", systemImage: "hand.raised")
                }
            }

            Section("Hilfe") {
                Link(destination: AppLinks.support) {
                    Label("Support & Kontakt", systemImage: "questionmark.circle")
                }
            }
        }
        .navigationTitle("Über Restzeit")
    }

    private func aboutRow(_ symbol: String, _ title: String, _ text: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Color.brand)
        }
    }
}
