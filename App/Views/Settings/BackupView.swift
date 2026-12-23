import CloudKit
import RestzeitCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Datei für „Exportieren“ (JSON-Sicherung oder CSV-Tabelle).
struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }

    var data: Data
    var contentType: UTType
    var fileName: String

    init(data: Data, contentType: UTType, fileName: String) {
        self.data = data
        self.contentType = contentType
        self.fileName = fileName
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
        contentType = configuration.contentType
        fileName = AppInfo.name
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Eine eingelesene Sicherung, die auf Bestätigung wartet.
struct PendingRestore: Identifiable {
    let id = UUID()
    let archive: BackupArchive
    let fileName: String
}

private enum ImporterKind {
    case folder
    case backup

    var contentTypes: [UTType] {
        switch self {
        case .folder: return [.folder]
        case .backup: return [.json]
        }
    }
}

/// Zustand der iCloud-Synchronisierung.
enum CloudStatus {
    static func describe() async -> (text: String, isActive: Bool) {
        guard DataStack.isCloudKitConfigured else {
            return (L("In diesem Build nicht eingerichtet", "Not set up in this build"), false)
        }
        guard DataStack.isCloudSyncActive, let identifier = DataStack.cloudKitContainerIdentifier else {
            return (L("Nicht aktiv, Daten liegen nur auf diesem Gerät", "Not active, data is on this device only"), false)
        }
        do {
            switch try await CKContainer(identifier: identifier).accountStatus() {
            case .available:
                return (L("Aktiv, Daten liegen in deiner privaten iCloud", "Active, data is stored in your private iCloud"), true)
            case .noAccount:
                return (L("Kein iCloud-Account angemeldet", "Not signed in to iCloud"), false)
            case .restricted:
                return (L("iCloud ist eingeschränkt", "iCloud is restricted"), false)
            case .temporarilyUnavailable:
                return (L("iCloud ist vorübergehend nicht verfügbar", "iCloud is temporarily unavailable"), false)
            case .couldNotDetermine:
                return (L("Stand nicht feststellbar", "Status unavailable"), false)
            @unknown default:
                return (L("Stand unbekannt", "Status unknown"), false)
            }
        } catch {
            return (L("Stand nicht feststellbar", "Status unavailable"), false)
        }
    }
}

/// Alles, was Daten bewegt: Sicherung, iCloud, Export, Import und Löschen.
struct BackupView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Environment(AppRouter.self) private var router
    @Environment(MirrorService.self) private var mirror
    @Query private var items: [CountdownItem]
    @Query private var categories: [ItemCategory]
    @Query private var deleted: [DeletedEntry]

    @AppStorage(SettingsKey.autoBackupEnabled, store: AppGroup.defaults) private var autoEnabled = false
    @AppStorage(SettingsKey.autoBackupInterval, store: AppGroup.defaults) private var intervalRaw = AutoBackupInterval.daily.rawValue
    @AppStorage(SettingsKey.autoBackupFolderName, store: AppGroup.defaults) private var folderName = ""
    @AppStorage(SettingsKey.lastAutoBackup, store: AppGroup.defaults) private var lastBackup: Double = 0

    @State private var cloudText = L("Wird geprüft …", "Checking …")
    @State private var cloudActive = false
    @State private var importerKind: ImporterKind = .backup
    @State private var showImporter = false
    @State private var exportDocument: ExportDocument?
    @State private var showExporter = false
    @State private var pendingRestore: PendingRestore?
    @State private var showDeleteAll = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var isSaving = false
#if DEBUG
    @State private var schemaSetupRunning = false
#endif

    var body: some View {
        Form {
            Group {
                autoBackupSection
                cloudSection
                manualSection
                importSection
                Section {
                    NavigationLink(value: SettingsRoute.trash) {
                        HStack {
                            SettingsLabel(L("Zuletzt gelöscht", "Recently deleted"), symbol: "trash",
                                          detail: L("Lässt sich 30 Tage lang zurückholen", "Can be restored for 30 days"))
                            Spacer(minLength: 8)
                            if !deleted.isEmpty {
                                Text("\(deleted.count)")
                                    .monospacedDigit()
                                    .foregroundStyle(theme.ink2)
                                    .accessibilityLabel(AppText.entries(deleted.count))
                            }
                        }
                    }
                }
                Section {
                    Button(L("Alle Daten löschen", "Delete all data"), role: .destructive) {
                        showDeleteAll = true
                    }
                } footer: {
                    Text(L("\(AppText.entries(items.count)) in \(categories.count) Listen", "\(AppText.entries(items.count)) in \(categories.count) lists"))
                }
#if DEBUG
                developerSection
#endif
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Daten und Sicherung", "Data and backup"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let status = await CloudStatus.describe()
            cloudText = status.text
            cloudActive = status.isActive
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: importerKind.contentTypes) { result in
            handleImport(result)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: exportDocument?.contentType ?? .json,
            defaultFilename: exportDocument?.fileName
        ) { result in
            switch result {
            case .success: toasts.show(L("Datei gespeichert", "File saved"))
            case .failure(let error): fail(error)
            }
        }
        .sheet(item: $pendingRestore) { pending in
            RestoreConfirmView(pending: pending)
        }
        .confirmationDialog(L("Wirklich alle Daten löschen?", "Really delete all data?"), isPresented: $showDeleteAll, titleVisibility: .visible) {
            Button(L("Alles löschen", "Delete everything"), role: .destructive) {
                MirrorService.shared.disconnectAll()
                BackupService.deleteAllData(context: context)
                toasts.show(L("Alle Daten gelöscht", "All data deleted"), systemImage: "trash.fill")
            }
        } message: {
            Text(L("Einträge, Listen, Verlauf und zuletzt Gelöschtes verschwinden, mit iCloud auch auf deinen anderen Geräten. Kalender und Erinnerungen bleiben unverändert, auch die Kopien unter „\(AppInfo.name)“. Erstelle vorher eine Sicherung, wenn du die Daten noch brauchst.",
                   "Entries, lists, history and recently deleted entries disappear, with iCloud also on your other devices. Calendar and Reminders stay as they are, including the copies under “\(AppInfo.name)”. Create a backup first if you still need the data."))
        }
        .alert(L("Das hat nicht geklappt", "That didn't work"), isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private func fail(_ error: Error) {
        errorMessage = error.localizedDescription
        showError = true
    }

    // MARK: Abschnitte

#if DEBUG
    /// Nur in Builds aus Xcode sichtbar, nie in der App-Store-Version.
    private var developerSection: some View {
        Section {
            Button {
                runSchemaSetup()
            } label: {
                HStack {
                    Label("iCloud-Schema anlegen", systemImage: "icloud.and.arrow.up")
                    Spacer()
                    if schemaSetupRunning {
                        ProgressView()
                    }
                }
            }
            .disabled(schemaSetupRunning || !DataStack.isCloudKitConfigured)
        } header: {
            Text("Entwicklung")
        } footer: {
            Text("Nur in Builds aus Xcode sichtbar. Vor „Deploy Schema Changes“ in der CloudKit Console einmal ausführen: Legt alle Datentypen und Felder in der Entwicklungsumgebung an. Deine Einträge bleiben unverändert.")
        }
    }

    private func runSchemaSetup() {
        schemaSetupRunning = true
        Task {
            let failure = await Task.detached(priority: .userInitiated) { () -> String? in
                do {
                    try CloudKitSchemaSetup.run()
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }.value
            schemaSetupRunning = false
            if let failure {
                errorMessage = "iCloud-Schema konnte nicht angelegt werden: \(failure)"
                showError = true
            } else {
                toasts.show("iCloud-Schema angelegt", systemImage: "checkmark.icloud.fill")
            }
        }
    }
#endif

    private var cloudSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: cloudActive ? "checkmark.icloud.fill" : "icloud.slash")
                    .foregroundStyle(cloudActive ? theme.good : theme.ink2)
                    .frame(width: 26)
                SettingsText(L("iCloud-Synchronisierung", "iCloud sync"), detail: cloudText)
            }
        } header: {
            SectionTitle(title: "iCloud")
        } footer: {
            Text(cloudActive
                 ? L("Deine Einträge erscheinen auf allen deinen Geräten und kommen nach einer Neuinstallation von selbst zurück.",
                     "Your entries appear on all your devices and come back by themselves after reinstalling.")
                 : L("Ohne iCloud schützt dich die automatische Sicherung.", "Without iCloud, the automatic backup protects you."))
        }
    }

    private var autoBackupSection: some View {
        Section {
            Toggle(isOn: $autoEnabled.animation()) {
                SettingsText(L("Automatisch sichern", "Back up automatically"),
                             detail: L("Die letzten 14 Sicherungen bleiben erhalten", "The last 14 backups are kept"))
            }
            if autoEnabled {
                Picker(L("Wann", "When"), selection: $intervalRaw) {
                    ForEach(AutoBackupInterval.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Menu {
                    Button(L("Ordner „\(AppInfo.name)“ auf dem iPhone", "“\(AppInfo.name)” folder on iPhone")) {
                        AutoBackup.removeFolder()
                        folderName = ""
                    }
                    Button(L("Eigenen Ordner wählen …", "Choose your own folder …")) {
                        importerKind = .folder
                        showImporter = true
                    }
                } label: {
                    LabeledContent(L("Ordner", "Folder"), value: folderName.isEmpty ? L("Auf dem iPhone", "On iPhone") : folderName)
                }
                HStack {
                    SettingsText(L("Letzte Sicherung", "Last backup"), detail: lastBackup > 0
                                 ? AppFormat.listDate(Date(timeIntervalSince1970: lastBackup), isAllDay: false)
                                 : L("Noch keine", "None yet"))
                    Spacer()
                    if isSaving {
                        ProgressView()
                    } else {
                        Button(L("Jetzt sichern", "Back up now")) { backupNow() }
                            .buttonStyle(.borderless)
                    }
                }
            }
        } header: {
            SectionTitle(title: L("Automatische Sicherung", "Automatic backup"))
        } footer: {
            if autoEnabled {
                Text(folderName.isEmpty
                     ? L("Du findest die Dateien in der App „Dateien“ unter „Auf meinem iPhone“, \(AppInfo.name). Dieser Ordner verschwindet mit der App. Ein eigener Ordner in iCloud Drive bleibt auch danach erhalten.",
                         "You find the files in the Files app under “On My iPhone”, \(AppInfo.name). This folder disappears together with the app. A folder of your own in iCloud Drive stays.")
                     : L("Die Dateien liegen in deinem Ordner und bleiben auch erhalten, wenn du die App löschst.",
                         "The files are in your folder and stay there even if you delete the app."))
            }
        }
        .onChange(of: autoEnabled) { _, isOn in
            if isOn { backupNow() }
        }
    }

    private var manualSection: some View {
        Section {
            Button {
                exportBackup()
            } label: {
                SettingsLabel(L("Sicherung exportieren", "Export backup"), symbol: "square.and.arrow.up")
            }
            Button {
                importerKind = .backup
                showImporter = true
            } label: {
                SettingsLabel(L("Sicherung wiederherstellen", "Restore backup"), symbol: "clock.arrow.circlepath")
            }
            Button {
                exportCSV()
            } label: {
                SettingsLabel(L("Als Tabelle exportieren (CSV)", "Export as table (CSV)"), symbol: "tablecells")
            }
        } header: {
            SectionTitle(title: L("Von Hand", "Manual"))
        } footer: {
            Text(L("Eine Sicherung enthält alle Einträge, Listen und den Verlauf. Die Tabelle lässt sich in Numbers oder Excel öffnen.",
                   "A backup contains all entries, lists and the history. The table opens in Numbers or Excel."))
        }
    }

    private var importSection: some View {
        Section {
            Button {
                router.showingImport = true
            } label: {
                SettingsLabel(L("Importieren", "Import"), symbol: "square.and.arrow.down",
                              detail: mirror.isAutomatic
                                  ? L("Kalenderdatei oder Abo-Adresse", "Calendar file or subscription")
                                  : L("Einmalig aus Kalendern, Erinnerungen oder einer Datei", "Once, from calendars, reminders or a file"))
            }
        }
    }

    // MARK: Aktionen

    private func exportBackup() {
        do {
            exportDocument = ExportDocument(
                data: try BackupService.exportData(context: context),
                contentType: .json,
                fileName: BackupService.exportFileName.replacingOccurrences(of: ".json", with: "")
            )
            showExporter = true
        } catch {
            fail(error)
        }
    }

    private func exportCSV() {
        exportDocument = ExportDocument(
            data: BackupService.csvData(context: context),
            contentType: .commaSeparatedText,
            fileName: BackupService.csvFileName.replacingOccurrences(of: ".csv", with: "")
        )
        showExporter = true
    }

    private func backupNow() {
        guard !isSaving else { return }
        isSaving = true
        Task {
            do {
                try await AutoBackup.performBackup(context: context)
                toasts.show(L("Sicherung gespeichert", "Backup saved"))
            } catch {
                fail(error)
            }
            isSaving = false
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            switch importerKind {
            case .folder:
                try AutoBackup.setFolder(url)
                folderName = AutoBackup.folderName ?? url.lastPathComponent
                autoEnabled = true
                backupNow()
            case .backup:
                pendingRestore = PendingRestore(archive: try BackupService.readArchive(from: url), fileName: url.lastPathComponent)
            }
        } catch {
            fail(error)
        }
    }
}

/// Vorschau und Bestätigung einer Wiederherstellung.
struct RestoreConfirmView: View {
    let pending: PendingRestore

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(ToastCenter.self) private var toasts
    @State private var mode: RestoreMode = .merge

    var body: some View {
        let plan = BackupService.plan(for: pending.archive, mode: mode, context: context)
        NavigationStack {
            Form {
                Group {
                    Section {
                        LabeledContent(L("Datei", "File"), value: pending.fileName)
                        LabeledContent(L("Erstellt", "Created"), value: AppFormat.listDate(pending.archive.exportedAt, isAllDay: false))
                        LabeledContent(L("Einträge", "Entries"), value: "\(pending.archive.items.count)")
                        LabeledContent(L("Listen", "Lists"), value: "\(pending.archive.categories.count)")
                        LabeledContent(L("Erledigungen", "Completions"), value: "\(pending.archive.completionCount)")
                    }
                    Section {
                        Picker(L("Art", "Mode"), selection: $mode) {
                            Text(L("Zusammenführen", "Merge")).tag(RestoreMode.merge)
                            Text(L("Ersetzen", "Replace")).tag(RestoreMode.replace)
                        }
                        .pickerStyle(.segmented)
                        Text(plan.summary)
                            .font(.subheadline)
                    } footer: {
                        Text(mode == .merge
                             ? L("Fehlende Einträge werden ergänzt. Vorhandene ändern sich nur, wenn sie in der Sicherung neuer sind.",
                                 "Missing entries are added. Existing ones only change if the backup has a newer version.")
                             : L("Alle aktuellen Einträge, Listen und der Verlauf werden gelöscht und durch die Sicherung ersetzt.",
                                 "All current entries, lists and the history are deleted and replaced by the backup."))
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(L("Wiederherstellen", "Restore"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Wiederherstellen", "Restore")) {
                        let result = BackupService.restore(pending.archive, mode: mode, context: context)
                        let count = result.itemsToInsert.count + result.itemsToUpdate.count
                        toasts.show(L("\(AppText.entries(count)) wiederhergestellt", "\(AppText.entries(count)) restored"), systemImage: "arrow.down.doc.fill")
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
