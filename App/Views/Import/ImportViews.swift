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

/// Einmaliger Import. Dauerhaft verbinden lässt sich ein Kalender in den Einstellungen; ist das geschehen,
/// bleibt hier nur die Datei, denn alles andere kommt von selbst.
struct ImportHubView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(MirrorService.self) private var mirror

    var body: some View {
        NavigationStack {
            List {
                Group {
                    if !mirror.isAutomatic {
                        Section {
                            Button {
                                dismiss()
                                router.openSettings(.sync)
                            } label: {
                                SettingsLabel(L("Dauerhaft verbinden", "Connect permanently"), symbol: "arrow.triangle.2.circlepath",
                                              detail: L("Kalender und Erinnerungen in beide Richtungen abgleichen", "Keep Calendar and Reminders in sync both ways"))
                            }
                        }
                    }
                    Section {
                        if !mirror.isAutomatic {
                            NavigationLink {
                                CalendarImportView(kind: .events) { dismiss() }
                            } label: {
                                SettingsLabel(L("Termine aus Kalendern", "Events from calendars"), symbol: "calendar")
                            }
                            NavigationLink {
                                CalendarImportView(kind: .reminders) { dismiss() }
                            } label: {
                                SettingsLabel(L("Erinnerungen", "Reminders"), symbol: "checklist")
                            }
                        }
                        NavigationLink {
                            ICSImportView { dismiss() }
                        } label: {
                            SettingsLabel(L("Kalenderdatei oder Abo-Adresse", "Calendar file or subscription"), symbol: "link",
                                          detail: L("z. B. Ticket-Anhänge (.ics)", "e.g. ticket attachments (.ics)"))
                        }
                    } header: {
                        SectionTitle(title: L("Einmalig übernehmen", "Import once"))
                    } footer: {
                        Text(mirror.isAutomatic
                             ? L("Kalender und Erinnerungen sind verbunden, ihre Einträge kommen von selbst.",
                                 "Calendar and Reminders are connected; their entries appear by themselves.")
                             : L("\(AppInfo.name) sieht alle Kalender, die in iOS eingerichtet sind, auch von Google, Outlook und Yahoo. Zugangsdaten bekommt die App nicht.",
                                 "\(AppInfo.name) sees every calendar set up in iOS, including Google, Outlook and Yahoo. The app never receives any login details."))
                    }
                    Section {
                        DisclosureGroup(L("Google oder Outlook auf dem iPhone einrichten", "Set up Google or Outlook on your iPhone")) {
                            Text(L("Öffne die iOS-Einstellungen, dann Apps, Kalender, Kalenderaccounts und „Account hinzufügen“. Danach erscheinen die Kalender hier.",
                                   "Open iOS Settings, then Apps, Calendar, Calendar Accounts and “Add Account”. The calendars then appear here."))
                                .font(.footnote)
                                .foregroundStyle(theme.ink2)
                        }
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(L("Importieren", "Import"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Schließen", "Close")) { dismiss() }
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
    var title: String { self == .events ? L("Kalender", "Calendars") : L("Erinnerungen", "Reminders") }
}

struct CalendarImportView: View {
    let kind: CalendarImportKind
    let finish: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.openURL) private var openURL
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
                    Label(L("Zugriff erlauben", "Allow access"), systemImage: kind == .events ? "calendar" : "checklist")
                } description: {
                    Text(L("Du wählst danach selbst aus, was übernommen wird.", "You then choose what to import."))
                } actions: {
                    Button(L("Zugriff erlauben", "Allow access")) {
                        Task {
                            if kind == .events { await service.requestEventAccess() } else { await service.requestReminderAccess() }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            default:
                ContentUnavailableView {
                    Label(L("Kein Zugriff", "No access"), systemImage: "lock")
                } description: {
                    Text(L("Erlaube \(AppInfo.name) den vollen Zugriff in den iOS-Einstellungen.", "Allow \(AppInfo.name) full access in iOS Settings."))
                } actions: {
                    Button(L("iOS-Einstellungen öffnen", "Open iOS Settings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.page.ignoresSafeArea())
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
            Group {
                if calendars.isEmpty {
                    Text(L("Nichts gefunden.", "Nothing found."))
                        .foregroundStyle(theme.ink2)
                }
                ForEach(groups, id: \.key) { group in
                    Section {
                        ForEach(group.value) { row($0) }
                    } header: {
                        SectionTitle(title: group.key)
                    }
                }
                if kind == .events {
                    Section {
                        Picker(L("Zeitraum", "Period"), selection: $rangeDays) {
                            Text(L("30 Tage", "30 days")).tag(30)
                            Text(L("3 Monate", "3 months")).tag(90)
                            Text(L("6 Monate", "6 months")).tag(180)
                            Text(L("1 Jahr", "1 year")).tag(365)
                        }
                    } footer: {
                        Text(L("Wiederkehrende Termine erscheinen einmal und behalten ihren Rhythmus.", "Repeating events appear once and keep their rhythm."))
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .safeAreaInset(edge: .bottom) {
            Button(action: load) {
                if isLoading { ProgressView() } else { Text(L("Weiter", "Continue")) }
            }
            .buttonStyle(MainButtonStyle())
            .disabled(selectedIDs.isEmpty || isLoading)
            .padding(16)
        }
    }

    private func row(_ info: CalendarImportService.CalendarInfo) -> some View {
        let isSelected = selectedIDs.contains(info.id)
        return Button {
            if isSelected { selectedIDs.remove(info.id) } else { selectedIDs.insert(info.id) }
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(Color(hex: info.colorHex ?? ColorPalette.brandHex))
                    .frame(width: 12, height: 12)
                Text(info.title)
                    .foregroundStyle(theme.ink)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? theme.accent : theme.ink2)
                    .font(.title3)
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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

    @Environment(\.theme) private var theme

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
            Group {
                Section {
                    Button {
                        showFilePicker = true
                    } label: {
                        Label(L("Datei auswählen", "Choose a file"), systemImage: "doc.badge.plus")
                    }
                } header: {
                    SectionTitle(title: L("Kalenderdatei (.ics)", "Calendar file (.ics)"))
                } footer: {
                    Text(L("Zum Beispiel ein Ticket-Anhang aus Mail oder ein Export aus Outlook.", "For example a ticket attachment from Mail or an export from Outlook."))
                }
                Section {
                    TextField("https://", text: $urlText)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(L("Termine laden", "Load events")) { loadURL() }
                        .disabled(ICSImportService.normalizedURL(from: urlText) == nil || isLoading)
                } header: {
                    SectionTitle(title: L("Abo-Adresse", "Subscription address"))
                } footer: {
                    Text(L("Die Adresse bleibt auf diesem Gerät und wird nur zum Abrufen verwendet.", "The address stays on this device and is only used to fetch the events."))
                }
                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(theme.over)
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .overlay {
            if isLoading {
                ProgressView(L("Wird geladen …", "Loading …"))
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .navigationTitle(L("Kalenderdatei", "Calendar file"))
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
            let candidates = try ICSImportService.candidates(fromICS: text, sourceName: name.isEmpty ? L("Kalenderdatei", "Calendar file") : name)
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
                let candidates = try ICSImportService.candidates(fromICS: text, sourceName: url.host ?? L("Abo", "Subscription"))
                batch = CandidateBatch(title: url.host ?? L("Abo", "Subscription"), candidates: candidates)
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
        case .automatic: return L("Automatisch", "Automatic")
        case .task: return L("Aufgaben", "Tasks")
        case .event: return L("Ereignisse", "Events")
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
    @Environment(\.theme) private var theme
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
            Group {
                if batch.candidates.isEmpty {
                    EmptyHint(title: L("Keine Termine gefunden", "No events found"), systemImage: "calendar",
                              message: L("Im gewählten Zeitraum gibt es keine passenden Einträge.", "There are no matching entries in this period."))
                } else {
                    Section {
                        Picker(L("Übernehmen als", "Import as"), selection: $kindChoice) {
                            ForEach(KindChoice.allCases) { Text($0.title).tag($0) }
                        }
                        Picker(L("Liste", "List"), selection: $categoryID) {
                            Text(L("Keine", "None")).tag(UUID?.none)
                            ForEach(categories) { Text($0.name).tag(UUID?.some($0.id)) }
                        }
                    } footer: {
                        Text(L("Automatisch heißt: Termine werden Ereignisse, Erinnerungen werden Aufgaben.", "Automatic means: events stay events, reminders become tasks."))
                    }
                    Section {
                        ForEach(batch.candidates) { candidateRow($0) }
                    } header: {
                        HStack {
                            Text(L("\(batch.candidates.count) gefunden", "\(batch.candidates.count) found"))
                            Spacer()
                            if !selectable.isEmpty {
                                Button(selection.count == selectable.count ? L("Keine auswählen", "Select none") : L("Alle auswählen", "Select all")) {
                                    selection = selection.count == selectable.count ? [] : Set(selectable.map(\.id))
                                }
                                .font(.footnote.weight(.semibold))
                            }
                        }
                        .textCase(nil)
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(batch.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !batch.candidates.isEmpty {
                Button(selection.isEmpty ? L("Einträge auswählen", "Select entries") : L("\(selection.count) übernehmen", "Import \(selection.count)")) {
                    importSelected()
                }
                .buttonStyle(MainButtonStyle())
                .disabled(selection.isEmpty)
                .padding(16)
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
            if isSelected { selection.remove(candidate.id) } else { selection.insert(candidate.id) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isImported ? "checkmark.seal.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(isSelected && !isImported ? theme.accent : theme.ink2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(candidate.title)
                        .foregroundStyle(theme.ink)
                        .fontWeight(.medium)
                    Text(subtitle(for: candidate))
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                    if isImported {
                        Text(L("Bereits übernommen", "Already imported"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.ink2)
                    } else if candidate.hasComplexRecurrence {
                        Text(L("Wiederholung wird vereinfacht übernommen", "Repeat rule will be simplified"))
                            .font(.caption)
                            .foregroundStyle(theme.over)
                    }
                }
                Spacer(minLength: 0)
            }
            .opacity(isImported ? 0.6 : 1)
        }
        .disabled(isImported)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func subtitle(for candidate: ImportCandidate) -> String {
        var parts = [AppFormat.listDate(candidate.nextDate, isAllDay: candidate.isAllDay)]
        if candidate.rule.isRepeating {
            parts.append(AppText.ruleDescription(candidate.rule))
        }
        parts.append(candidate.sourceName)
        return parts.joined(separator: " · ")
    }

    private func importSelected() {
        let chosen = batch.candidates.filter { selection.contains($0.id) && !imported.contains($0.id) }
        guard !chosen.isEmpty else { return }
        let category = categoryID.flatMap { id in categories.first { $0.id == id } }
        let count = ImportService.importCandidates(chosen, kindOverride: kindChoice.kind, category: category, context: context)
        toasts.show(L("\(AppText.entries(count)) übernommen", "\(AppText.entries(count)) imported"), systemImage: "calendar.badge.checkmark")
        finish()
    }
}
