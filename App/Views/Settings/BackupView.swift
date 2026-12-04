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
        fileName = "Restzeit"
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
            return ("In diesem Build nicht eingerichtet", false)
        }
        guard DataStack.isCloudSyncActive, let identifier = DataStack.cloudKitContainerIdentifier else {
            return ("Nicht aktiv – Daten liegen nur auf diesem Gerät", false)
        }
        do {
            switch try await CKContainer(identifier: identifier).accountStatus() {
            case .available:
                return ("Aktiv – Daten werden in deiner privaten iCloud gespeichert", true)
            case .noAccount:
                return ("Kein iCloud-Account angemeldet", false)
            case .restricted:
                return ("iCloud ist eingeschränkt", false)
            case .temporarilyUnavailable:
                return ("iCloud ist vorübergehend nicht verfügbar", false)
            case .couldNotDetermine:
                return ("Status konnte nicht ermittelt werden", false)
            @unknown default:
                return ("Status unbekannt", false)
            }
        } catch {
            return ("Status konnte nicht ermittelt werden", false)
        }
    }
}

struct BackupView: View {
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts
    @Query private var items: [CountdownItem]
    @Query private var categories: [ItemCategory]

    @AppStorage(SettingsKey.autoBackupEnabled, store: AppGroup.defaults) private var autoEnabled = false
    @AppStorage(SettingsKey.autoBackupInterval, store: AppGroup.defaults) private var intervalRaw = AutoBackupInterval.daily.rawValue
    @AppStorage(SettingsKey.autoBackupFolderName, store: AppGroup.defaults) private var folderName = ""
    @AppStorage(SettingsKey.lastAutoBackup, store: AppGroup.defaults) private var lastBackup: Double = 0

    @State private var cloudText = "Wird geprüft …"
    @State private var cloudActive = false
    @State private var importerKind: ImporterKind = .backup
    @State private var showImporter = false
    @State private var exportDocument: ExportDocument?
    @State private var showExporter = false
    @State private var pendingRestore: PendingRestore?
    @State private var showDeleteAll = false
    @State private var errorMessage: String?
#if DEBUG
    @State private var schemaSetupRunning = false
#endif

    var body: some View {
        Form {
            cloudSection
            autoBackupSection
            manualSection
            Section {
                Button("Alle Daten löschen …", role: .destructive) {
                    showDeleteAll = true
                }
            } footer: {
                Text("\(items.count) Einträge · \(categories.count) Kategorien")
            }
#if DEBUG
            developerSection
#endif
        }
        .navigationTitle("Datensicherung")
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
            case .success:
                toasts.show("Datei gespeichert", systemImage: "checkmark.circle.fill")
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .sheet(item: $pendingRestore) { pending in
            RestoreConfirmView(pending: pending)
        }
        .confirmationDialog("Wirklich alle Daten löschen?", isPresented: $showDeleteAll, titleVisibility: .visible) {
            Button("Alles löschen", role: .destructive) {
                BackupService.deleteAllData(context: context)
                Task { await DerivedData.refresh(context: context) }
                toasts.show("Alle Daten gelöscht", systemImage: "trash.fill")
            }
        } message: {
            Text("Einträge, Kategorien und Verlauf werden gelöscht – mit iCloud auch auf deinen anderen Geräten. Erstelle vorher eine Sicherung, wenn du die Daten noch brauchst.")
        }
        .alert("Fehler", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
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
            } else {
                toasts.show("iCloud-Schema angelegt", systemImage: "checkmark.icloud.fill")
            }
        }
    }
#endif

    private var cloudSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("iCloud-Synchronisierung")
                    Text(cloudText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: cloudActive ? "checkmark.icloud.fill" : "icloud.slash")
                    .foregroundStyle(cloudActive ? Color.green : Color.secondary)
            }
        } footer: {
            Text(cloudActive
                 ? "Deine Einträge werden automatisch mit deinen Geräten abgeglichen. Nach einer Neuinstallation (gleiche Apple-ID) kommen sie von selbst zurück."
                 : "Ohne iCloud schützt dich die automatische Sicherung unten: Die Dateien liegen außerhalb der App und bleiben beim Löschen der App erhalten.")
        }
    }

    private var autoBackupSection: some View {
        Section {
            if folderName.isEmpty {
                Button {
                    importerKind = .folder
                    showImporter = true
                } label: {
                    Label("Ordner auswählen …", systemImage: "folder.badge.plus")
                }
            } else {
                Toggle("Automatisch sichern", isOn: $autoEnabled)
                LabeledContent("Ordner", value: folderName)
                Picker("Häufigkeit", selection: $intervalRaw) {
                    ForEach(AutoBackupInterval.allCases) { interval in
                        Text(interval.title).tag(interval.rawValue)
                    }
                }
                LabeledContent("Letzte Sicherung", value: lastBackup > 0
                               ? AppFormat.listDate(Date(timeIntervalSince1970: lastBackup), isAllDay: false)
                               : "Noch keine")
                Button {
                    backupNow()
                } label: {
                    Label("Jetzt sichern", systemImage: "arrow.clockwise.icloud")
                }
                Button {
                    importerKind = .folder
                    showImporter = true
                } label: {
                    Label("Anderen Ordner wählen …", systemImage: "folder")
                }
                Button("Automatische Sicherung beenden", role: .destructive) {
                    AutoBackup.removeFolder()
                    folderName = ""
                    autoEnabled = false
                }
            }
        } header: {
            Text("Automatische Sicherung")
        } footer: {
            Text("Empfohlen: einen Ordner in „iCloud Drive“ wählen. Restzeit legt dort regelmäßig eine Sicherungsdatei ab (die letzten 14 bleiben erhalten). Nach einer Neuinstallation kannst du sie unten über „Sicherung wiederherstellen“ einlesen.")
        }
    }

    private var manualSection: some View {
        Section {
            Button {
                exportBackup()
            } label: {
                Label("Sicherung exportieren …", systemImage: "square.and.arrow.up")
            }
            Button {
                importerKind = .backup
                showImporter = true
            } label: {
                Label("Sicherung wiederherstellen …", systemImage: "square.and.arrow.down")
            }
            Button {
                exportCSV()
            } label: {
                Label("Als Tabelle exportieren (CSV)", systemImage: "tablecells")
            }
        } header: {
            Text("Manuell")
        } footer: {
            Text("Die Sicherung ist eine JSON-Datei mit allen Einträgen, Kategorien und dem Verlauf. Die Tabelle lässt sich in Numbers oder Excel öffnen.")
        }
    }

    // MARK: Aktionen

    private func exportBackup() {
        do {
            let data = try BackupService.exportData(context: context)
            exportDocument = ExportDocument(
                data: data,
                contentType: .json,
                fileName: BackupService.exportFileName.replacingOccurrences(of: ".json", with: "")
            )
            showExporter = true
        } catch {
            errorMessage = error.localizedDescription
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
        do {
            try AutoBackup.performBackup(context: context)
            lastBackup = AppSettings.defaults.double(forKey: SettingsKey.lastAutoBackup)
            toasts.show("Sicherung gespeichert", systemImage: "checkmark.icloud.fill")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .success(let url):
            switch importerKind {
            case .folder:
                do {
                    try AutoBackup.setFolder(url)
                    folderName = AutoBackup.folderName ?? url.lastPathComponent
                    autoEnabled = true
                    backupNow()
                } catch {
                    errorMessage = error.localizedDescription
                }
            case .backup:
                do {
                    let archive = try BackupService.readArchive(from: url)
                    pendingRestore = PendingRestore(archive: archive, fileName: url.lastPathComponent)
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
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
                Section("Sicherung") {
                    LabeledContent("Datei", value: pending.fileName)
                    LabeledContent("Erstellt", value: AppFormat.listDate(pending.archive.exportedAt, isAllDay: false))
                    LabeledContent("Einträge", value: "\(pending.archive.items.count)")
                    LabeledContent("Kategorien", value: "\(pending.archive.categories.count)")
                    LabeledContent("Verlaufseinträge", value: "\(pending.archive.completionCount)")
                }
                Section {
                    Picker("Art", selection: $mode) {
                        Text("Zusammenführen").tag(RestoreMode.merge)
                        Text("Ersetzen").tag(RestoreMode.replace)
                    }
                    .pickerStyle(.segmented)
                    Text(plan.summary)
                        .font(.subheadline)
                } footer: {
                    Text(mode == .merge
                         ? "Fehlende Einträge werden ergänzt. Vorhandene werden nur aktualisiert, wenn sie in der Sicherung neuer sind."
                         : "Alle aktuellen Einträge, Kategorien und der Verlauf werden gelöscht und durch die Sicherung ersetzt.")
                }
            }
            .navigationTitle("Wiederherstellen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Wiederherstellen") {
                        let result = BackupService.restore(pending.archive, mode: mode, context: context)
                        Task { await DerivedData.refresh(context: context) }
                        let count = result.itemsToInsert.count + result.itemsToUpdate.count
                        toasts.show(count == 1 ? "1 Eintrag wiederhergestellt" : "\(count) Einträge wiederhergestellt", systemImage: "arrow.down.doc.fill")
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
