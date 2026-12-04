import EventKit
import RestzeitCore
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Gefundene Termine, die übernommen werden können.
struct CandidateBatch: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let candidates: [ImportCandidate]
}

/// Einstieg: Kalender, Erinnerungen oder Kalenderdatei.
struct ImportHubView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        CalendarImportView(kind: .events) { dismiss() }
                    } label: {
                        Label("Termine aus Kalendern", systemImage: "calendar")
                    }
                    NavigationLink {
                        CalendarImportView(kind: .reminders) { dismiss() }
                    } label: {
                        Label("Erinnerungen", systemImage: "checklist")
                    }
                } header: {
                    Text("Auf diesem iPhone")
                } footer: {
                    Text("Restzeit liest alle Kalender, die in iOS eingerichtet sind – iCloud, Google, Outlook/Exchange, Yahoo und andere. Es werden keine Zugangsdaten an Restzeit übergeben.")
                }

                Section {
                    NavigationLink {
                        ICSImportView { dismiss() }
                    } label: {
                        Label("Kalenderdatei oder Abo-Adresse", systemImage: "link")
                    }
                } header: {
                    Text("Datei oder Internet")
                } footer: {
                    Text("Für .ics-Dateien (z. B. Ticket-Anhänge) oder die „Privatadresse im iCal-Format“ eines Google-Kalenders.")
                }

                Section("Hilfe") {
                    DisclosureGroup("Google-Kalender auf dem iPhone einrichten") {
                        Text("Einstellungen → Apps → Kalender → Kalenderaccounts → Account hinzufügen → Google. Danach erscheinen die Google-Kalender hier unter „Termine aus Kalendern“.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    DisclosureGroup("Outlook, Exchange oder andere") {
                        Text("Einstellungen → Apps → Kalender → Kalenderaccounts → Account hinzufügen → Microsoft Exchange, Outlook.com oder „Andere“ (CalDAV). Alternativ den Kalender als .ics-Datei exportieren und hier öffnen.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    DisclosureGroup("Was wird übernommen?") {
                        Text("Titel, Datum, Uhrzeit, Notizen und Ort sowie einfache Wiederholungen (täglich, wöchentlich, monatlich, jährlich). Die Einträge sind danach unabhängig vom Kalender – Änderungen im Kalender werden nicht automatisch nachgezogen. Bereits übernommene Termine werden erkannt.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Importieren")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Kalender & Erinnerungen

enum CalendarImportKind {
    case events
    case reminders

    var entityType: EKEntityType { self == .events ? .event : .reminder }
    var settingsKey: String { self == .events ? SettingsKey.selectedCalendarIDs : SettingsKey.selectedReminderListIDs }
    var title: String { self == .events ? "Kalender" : "Erinnerungen" }
}

struct CalendarImportView: View {
    let kind: CalendarImportKind
    let finish: () -> Void

    @Environment(CalendarImportService.self) private var service
    @State private var selectedIDs: Set<String> = []
    @State private var rangeDays = 180
    @State private var batch: CandidateBatch?
    @State private var isLoading = false

    private var status: EKAuthorizationStatus {
        kind == .events ? service.eventStatus : service.reminderStatus
    }

    var body: some View {
        Group {
            switch status {
            case .fullAccess:
                calendarList
            case .notDetermined:
                ContentUnavailableView {
                    Label("Zugriff erlauben", systemImage: kind == .events ? "calendar" : "checklist")
                } description: {
                    Text(kind == .events
                         ? "Restzeit liest deine Termine nur, um ausgewählte davon zu übernehmen. Es wird nichts verändert."
                         : "Restzeit liest deine Erinnerungen nur, um ausgewählte davon als Aufgaben zu übernehmen.")
                } actions: {
                    Button("Zugriff erlauben") {
                        Task {
                            if kind == .events {
                                await service.requestEventAccess()
                            } else {
                                await service.requestReminderAccess()
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            default:
                ContentUnavailableView {
                    Label("Kein Zugriff", systemImage: "lock")
                } description: {
                    Text("Erlaube Restzeit den vollen Zugriff in den Einstellungen unter Datenschutz & Sicherheit → \(kind == .events ? "Kalender" : "Erinnerungen").")
                } actions: {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Link("Einstellungen öffnen", destination: url)
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $batch) { batch in
            ImportCandidateList(batch: batch, finish: finish)
        }
        .onAppear {
            service.refreshStatus()
            selectedIDs = AppSettings.stringSet(forKey: kind.settingsKey)
        }
    }

    private var calendarList: some View {
        let calendars = service.calendars(for: kind.entityType)
        let groups = Dictionary(grouping: calendars, by: \.sourceTitle).sorted { $0.key < $1.key }
        return List {
            if calendars.isEmpty {
                Text("Keine \(kind.title) gefunden.")
                    .foregroundStyle(.secondary)
            }
            ForEach(groups, id: \.key) { group in
                Section(group.key) {
                    ForEach(group.value) { info in
                        Button {
                            if selectedIDs.contains(info.id) {
                                selectedIDs.remove(info.id)
                            } else {
                                selectedIDs.insert(info.id)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Color(hex: info.colorHex ?? ColorPalette.brandHex))
                                    .frame(width: 12, height: 12)
                                Text(info.title)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: selectedIDs.contains(info.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedIDs.contains(info.id) ? Color.brand : Color.secondary)
                                    .font(.title3)
                            }
                        }
                    }
                }
            }
            if kind == .events {
                Section {
                    Picker("Zeitraum", selection: $rangeDays) {
                        Text("30 Tage").tag(30)
                        Text("3 Monate").tag(90)
                        Text("6 Monate").tag(180)
                        Text("1 Jahr").tag(365)
                    }
                } footer: {
                    Text("Wiederkehrende Termine erscheinen einmal und behalten ihren Rhythmus.")
                }
            }
            Section {
                Button {
                    load()
                } label: {
                    HStack {
                        Spacer()
                        if isLoading {
                            ProgressView()
                        } else {
                            Text(kind == .events ? "Termine anzeigen" : "Erinnerungen anzeigen")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(selectedIDs.isEmpty || isLoading)
            }
        }
    }

    private func load() {
        AppSettings.setStringSet(selectedIDs, forKey: kind.settingsKey)
        isLoading = true
        Task {
            let candidates: [ImportCandidate]
            switch kind {
            case .events:
                candidates = service.eventCandidates(calendarIDs: selectedIDs, days: rangeDays)
            case .reminders:
                candidates = await service.reminderCandidates(listIDs: selectedIDs)
            }
            isLoading = false
            batch = CandidateBatch(title: kind.title, candidates: candidates)
        }
    }
}

// MARK: - Kalenderdatei / Abo-Adresse

struct ICSImportView: View {
    let finish: () -> Void
    var initialFileURL: URL?

    @State private var urlText = AppSettings.defaults.string(forKey: SettingsKey.lastICSURL) ?? ""
    @State private var showFilePicker = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var batch: CandidateBatch?
    @State private var didLoadInitialFile = false

    static var contentTypes: [UTType] {
        var types: [UTType] = [.calendarEvent]
        if let ics = UTType(filenameExtension: "ics") { types.append(ics) }
        types.append(.plainText)
        return types
    }

    var body: some View {
        Form {
            Section {
                Button {
                    showFilePicker = true
                } label: {
                    Label("Datei auswählen …", systemImage: "doc.badge.plus")
                }
            } header: {
                Text("Kalenderdatei (.ics)")
            } footer: {
                Text("Zum Beispiel ein Ticket-Anhang aus Mail, ein Export aus Outlook oder eine Datei aus iCloud Drive.")
            }

            Section {
                TextField("https:// oder webcal://", text: $urlText)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Termine laden") {
                    loadURL()
                }
                .disabled(ICSImportService.normalizedURL(from: urlText) == nil || isLoading)
            } header: {
                Text("Abo-Adresse")
            } footer: {
                Text("Google Kalender (im Browser): Einstellungen → Kalender auswählen → „Kalender integrieren“ → „Privatadresse im iCal-Format“. Die Adresse wird nur auf diesem Gerät gespeichert und nur für den Abruf verwendet.")
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }
        }
        .overlay {
            if isLoading {
                ProgressView("Wird geladen …")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .navigationTitle("Kalenderdatei")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: Self.contentTypes) { result in
            switch result {
            case .success(let url):
                loadFile(url)
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .navigationDestination(item: $batch) { batch in
            ImportCandidateList(batch: batch, finish: finish)
        }
        .onAppear {
            if let initialFileURL, !didLoadInitialFile {
                didLoadInitialFile = true
                loadFile(initialFileURL)
            }
        }
    }

    private func loadFile(_ url: URL) {
        errorMessage = nil
        do {
            let text = try ICSImportService.loadFile(url)
            let name = url.deletingPathExtension().lastPathComponent
            let candidates = try ICSImportService.candidates(fromICS: text, sourceName: name.isEmpty ? "Kalenderdatei" : name)
            batch = CandidateBatch(title: name, candidates: candidates)
            // Kopien im Posteingang der App werden nicht mehr gebraucht.
            if url.path.contains("/Inbox/") {
                try? FileManager.default.removeItem(at: url)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadURL() {
        guard let url = ICSImportService.normalizedURL(from: urlText) else {
            errorMessage = ICSImportService.ImportError.invalidURL.localizedDescription
            return
        }
        errorMessage = nil
        isLoading = true
        AppSettings.defaults.set(urlText, forKey: SettingsKey.lastICSURL)
        Task {
            do {
                let text = try await ICSImportService.loadRemote(url)
                let candidates = try ICSImportService.candidates(fromICS: text, sourceName: url.host ?? "Abo")
                batch = CandidateBatch(title: url.host ?? "Abo", candidates: candidates)
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}

// MARK: - Auswahl

private enum KindChoice: String, CaseIterable, Identifiable {
    case automatic, task, event
    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: return "Automatisch"
        case .task: return "Aufgaben"
        case .event: return "Ereignisse"
        }
    }

    var kind: ItemKind? {
        switch self {
        case .automatic: return nil
        case .task: return .task
        case .event: return .event
        }
    }
}

struct ImportCandidateList: View {
    let batch: CandidateBatch
    let finish: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @State private var selection: Set<String> = []
    @State private var imported: Set<String> = []
    @State private var kindChoice: KindChoice = .automatic
    @State private var categoryID: UUID?
    @State private var didSetUp = false

    private var selectable: [ImportCandidate] {
        batch.candidates.filter { !imported.contains($0.id) }
    }

    var body: some View {
        List {
            Section {
                Picker("Übernehmen als", selection: $kindChoice) {
                    ForEach(KindChoice.allCases) { choice in
                        Text(choice.title).tag(choice)
                    }
                }
                Picker("Kategorie", selection: $categoryID) {
                    Text("Keine").tag(UUID?.none)
                    ForEach(categories) { category in
                        Text(category.name).tag(UUID?.some(category.id))
                    }
                }
            } footer: {
                Text("Automatisch: Kalendertermine werden zu Ereignissen, Erinnerungen zu Aufgaben. Aufgaben bleiben offen, bis du sie erledigst.")
            }

            if batch.candidates.isEmpty {
                ContentUnavailableView(
                    "Keine Termine gefunden",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text("Im gewählten Zeitraum gibt es keine passenden Einträge.")
                )
            } else {
                Section {
                    ForEach(batch.candidates) { candidate in
                        candidateRow(candidate)
                    }
                } header: {
                    HStack {
                        Text("\(batch.candidates.count) gefunden")
                        Spacer()
                        if !selectable.isEmpty {
                            Button(selection.count == selectable.count ? "Keine" : "Alle") {
                                if selection.count == selectable.count {
                                    selection = []
                                } else {
                                    selection = Set(selectable.map(\.id))
                                }
                            }
                            .font(.footnote.weight(.semibold))
                            .textCase(nil)
                        }
                    }
                }
            }
        }
        .navigationTitle(batch.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !batch.candidates.isEmpty {
                Button {
                    importSelected()
                } label: {
                    Text(selection.isEmpty ? "Auswählen zum Übernehmen" : "\(selection.count) übernehmen")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(selection.isEmpty)
                .padding()
                .background(.bar)
            }
        }
        .onAppear {
            guard !didSetUp else { return }
            didSetUp = true
            imported = ImportService.importedIdentifiers(in: context)
            let open = batch.candidates.filter { !imported.contains($0.id) }
            // Kleine Mengen (z. B. eine Ticketdatei) direkt vorauswählen.
            if open.count <= 10 {
                selection = Set(open.map(\.id))
            }
        }
    }

    private func candidateRow(_ candidate: ImportCandidate) -> some View {
        let isImported = imported.contains(candidate.id)
        let isSelected = selection.contains(candidate.id)
        return Button {
            guard !isImported else { return }
            if isSelected {
                selection.remove(candidate.id)
            } else {
                selection.insert(candidate.id)
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isImported ? "checkmark.seal.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(isImported ? Color.secondary : (isSelected ? Color.brand : Color.secondary))
                VStack(alignment: .leading, spacing: 3) {
                    Text(candidate.title)
                        .foregroundStyle(.primary)
                        .fontWeight(.medium)
                    Text(subtitle(for: candidate))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if isImported {
                        Text("Bereits übernommen")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    } else if candidate.hasComplexRecurrence {
                        Text("Wiederholung wird vereinfacht übernommen")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                Spacer(minLength: 0)
                if let hex = candidate.colorHex {
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                }
            }
            .opacity(isImported ? 0.6 : 1)
        }
        .disabled(isImported)
    }

    private func subtitle(for candidate: ImportCandidate) -> String {
        var parts = [AppFormat.listDate(candidate.nextDate, isAllDay: candidate.isAllDay)]
        if candidate.rule.isRepeating {
            parts.append(GermanText.ruleDescription(candidate.rule))
        }
        parts.append(candidate.sourceName)
        return parts.joined(separator: " · ")
    }

    private func importSelected() {
        let chosen = batch.candidates.filter { selection.contains($0.id) && !imported.contains($0.id) }
        guard !chosen.isEmpty else { return }
        let category = categoryID.flatMap { id in categories.first { $0.id == id } }
        let count = ImportService.importCandidates(chosen, kindOverride: kindChoice.kind, category: category, context: context)
        toasts.show(count == 1 ? "1 Eintrag übernommen" : "\(count) Einträge übernommen", systemImage: "calendar.badge.checkmark")
        finish()
    }
}
