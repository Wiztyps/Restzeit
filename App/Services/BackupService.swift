import Foundation
import RestzeitCore
import SwiftData

/// Datensicherung als JSON-Datei (Export, Wiederherstellung, CSV).
@MainActor
enum BackupService {
    static func makeArchive(context: ModelContext) -> BackupArchive {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        return BackupArchive(
            exportedAt: .now,
            appVersion: AppInfo.version,
            categories: categories.map(\.record),
            items: items.map(\.record),
            rewards: ((try? context.fetch(FetchDescriptor<RewardItem>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []).map(\.record),
            points: ((try? context.fetch(FetchDescriptor<PointEntry>(sortBy: [SortDescriptor(\.date)]))) ?? []).map(\.record)
        )
    }

    static func exportData(context: ModelContext) throws -> Data {
        try makeArchive(context: context).encoded()
    }

    static var exportFileName: String {
        BackupArchive.fileName(for: .now, calendar: AppFormat.calendar)
    }

    static var csvFileName: String {
        exportFileName.replacingOccurrences(of: "Sicherung", with: "Export").replacingOccurrences(of: ".json", with: ".csv")
    }

    static func csvData(context: ModelContext) -> Data {
        let archive = makeArchive(context: context)
        let names = Dictionary(archive.categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let items = archive.items.sorted {
            $0.schedule.effectiveDueDate(now: .now, calendar: AppFormat.calendar)
                < $1.schedule.effectiveDueDate(now: .now, calendar: AppFormat.calendar)
        }
        let text = CSVExporter.csv(items: items, categoryNames: names, now: .now, calendar: AppFormat.calendar)
        return Data(text.utf8)
    }

    // MARK: Wiederherstellung

    static func readArchive(from url: URL) throws -> BackupArchive {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        var coordinationError: NSError?
        var result: Result<Data, Error> = .failure(BackupError.unreadable(""))
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readURL in
            result = Result { try Data(contentsOf: readURL) }
        }
        if let coordinationError { throw coordinationError }
        return try BackupArchive.decode(from: try result.get())
    }

    /// Plant die Wiederherstellung (für die Vorschau vor dem Bestätigen).
    static func plan(for archive: BackupArchive, mode: RestoreMode, context: ModelContext) -> RestorePlan {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        var existing: [UUID: Date] = [:]
        for item in items {
            existing[item.id] = max(existing[item.id] ?? .distantPast, item.updatedAt)
        }
        // Kategorien mit gleichem Namen gelten als vorhanden (werden zusammengeführt).
        let names = Set(categories.map { normalized($0.name) })
        var categoryIDs = Set(categories.map(\.id))
        for record in archive.categories where names.contains(normalized(record.name)) {
            categoryIDs.insert(record.id)
        }
        return RestorePlanner.plan(archive: archive, existingItems: existing, existingCategoryIDs: categoryIDs, mode: mode)
    }

    @discardableResult
    static func restore(_ archive: BackupArchive, mode: RestoreMode, context: ModelContext) -> RestorePlan {
        let plan = plan(for: archive, mode: mode, context: context)

        if plan.deletesExistingData {
            deleteAllData(context: context, save: false)
        }

        // Kategorien zuordnen bzw. anlegen.
        let existingCategories: [ItemCategory] = plan.deletesExistingData
            ? []
            : ((try? context.fetch(FetchDescriptor<ItemCategory>())) ?? [])
        var categoryByID: [UUID: ItemCategory] = [:]
        var categoryByName: [String: ItemCategory] = [:]
        for category in existingCategories {
            categoryByID[category.id] = category
            categoryByName[normalized(category.name)] = categoryByName[normalized(category.name)] ?? category
        }
        for record in archive.categories {
            if categoryByID[record.id] != nil { continue }
            if let sameName = categoryByName[normalized(record.name)] {
                categoryByID[record.id] = sameName
                continue
            }
            let category = ItemCategory(name: record.name, colorHex: record.colorHex, symbolName: SymbolCatalog.current(record.symbolName), sortOrder: record.sortOrder, spaceRaw: record.space)
            category.id = record.id
            context.insert(category)
            categoryByID[record.id] = category
            categoryByName[normalized(record.name)] = category
        }

        // Neue Einträge.
        for record in plan.itemsToInsert {
            let item = CountdownItem(title: record.title, schedule: record.schedule)
            context.insert(item)
            item.apply(record)
            item.category = record.categoryID.flatMap { categoryByID[$0] }
            insertHistory(record.completions, for: item, context: context)
        }

        // Aktualisierte Einträge (Sicherung ist neuer).
        if !plan.itemsToUpdate.isEmpty {
            let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
            let byID = Dictionary(grouping: items, by: \.id)
            for record in plan.itemsToUpdate {
                guard let item = byID[record.id]?.max(by: { $0.updatedAt < $1.updatedAt }) else { continue }
                item.apply(record)
                item.category = record.categoryID.flatMap { categoryByID[$0] }
                for old in item.completions ?? [] { context.delete(old) }
                insertHistory(record.completions, for: item, context: context)
            }
        }

        restoreRewards(archive, context: context)
        ItemActions.save(context)
        Maintenance.removeDuplicates(in: context)
        if plan.deletesExistingData { MirrorService.shared.relink(context: context) }
        return plan
    }

    private static func restoreRewards(_ archive: BackupArchive, context: ModelContext) {
        let rewards = Set(((try? context.fetch(FetchDescriptor<RewardItem>())) ?? []).map(\.id))
        for record in archive.rewards where !rewards.contains(record.id) {
            let reward = RewardItem(name: record.name, cost: record.cost, symbolName: record.symbolName)
            reward.id = record.id
            reward.createdAt = record.createdAt
            context.insert(reward)
        }
        let points = Set(((try? context.fetch(FetchDescriptor<PointEntry>())) ?? []).map(\.id))
        for record in archive.points where !points.contains(record.id) {
            let entry = PointEntry(date: record.date, amount: record.amount, title: record.title, kind: record.kind, referenceID: record.referenceID)
            entry.id = record.id
            context.insert(entry)
        }
    }

    private static func insertHistory(_ entries: [CompletionEntry], for item: CountdownItem, context: ModelContext) {
        for entry in entries {
            let record = CompletionRecord(
                completedAt: entry.completedAt, dueDate: entry.dueDate, wasSkipped: entry.wasSkipped,
                note: entry.note, hadDueDate: entry.hadDueDate
            )
            record.id = entry.id
            context.insert(record)
            record.item = item
        }
    }

    /// Löscht alle Einträge, Listen, Verläufe und Belohnungen (einzeln, damit iCloud die Löschung übernimmt).
    static func deleteAllData(context: ModelContext, save: Bool = true) {
        for item in (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? [] { context.delete(item) }
        for category in (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? [] { context.delete(category) }
        for record in (try? context.fetch(FetchDescriptor<CompletionRecord>())) ?? [] { context.delete(record) }
        for reward in (try? context.fetch(FetchDescriptor<RewardItem>())) ?? [] { context.delete(reward) }
        for entry in (try? context.fetch(FetchDescriptor<PointEntry>())) ?? [] { context.delete(entry) }
        if save { ItemActions.save(context) }
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

/// Automatische Sicherung.
///
/// Ohne weitere Auswahl liegen die Dateien im Ordner „Restzeit“ der Dateien-App. Wer einen eigenen Ordner
/// wählt (z. B. in iCloud Drive), behält die Sicherungen auch, wenn die App gelöscht wird.
/// Es werden die letzten 14 Sicherungen aufbewahrt.
@MainActor
enum AutoBackup {
    nonisolated static let keepCount = 14

    enum AutoBackupError: LocalizedError {
        case folderUnavailable

        var errorDescription: String? {
            switch self {
            case .folderUnavailable: return L("Auf den Sicherungsordner kann nicht zugegriffen werden. Bitte wähle ihn erneut aus.", "The backup folder cannot be accessed. Please choose it again.")
            }
        }
    }

    static var defaults: UserDefaults { AppSettings.defaults }

    static var isEnabled: Bool {
        defaults.bool(forKey: SettingsKey.autoBackupEnabled)
    }

    /// Eigener Ordner, `nil` = Ordner der App.
    static var folderName: String? { defaults.string(forKey: SettingsKey.autoBackupFolderName) }

    /// In der Dateien-App unter „Auf meinem iPhone › Restzeit › Sicherungen“.
    nonisolated static var defaultFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Sicherungen", isDirectory: true)
    }

    static var lastBackup: Date? {
        let value = defaults.double(forKey: SettingsKey.lastAutoBackup)
        return value > 0 ? Date(timeIntervalSince1970: value) : nil
    }

    static var interval: AutoBackupInterval {
        AutoBackupInterval(rawValue: defaults.string(forKey: SettingsKey.autoBackupInterval) ?? "") ?? .daily
    }

    /// Merkt sich den gewählten Ordner dauerhaft (Lesezeichen mit Zugriffsrecht).
    static func setFolder(_ url: URL) throws {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let bookmark = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
        defaults.set(bookmark, forKey: SettingsKey.autoBackupBookmark)
        defaults.set(url.lastPathComponent, forKey: SettingsKey.autoBackupFolderName)
        defaults.set(true, forKey: SettingsKey.autoBackupEnabled)
    }

    /// Zurück zum Ordner der App.
    static func removeFolder() {
        defaults.removeObject(forKey: SettingsKey.autoBackupBookmark)
        defaults.removeObject(forKey: SettingsKey.autoBackupFolderName)
    }

    /// Fingerabdruck der zuletzt gesicherten Daten: Ohne Änderung entsteht keine neue Datei.
    private static let fingerprintKey = "lastAutoBackupFingerprint"

    /// Sichert, wenn die letzte Sicherung länger als das gewählte Intervall zurückliegt.
    /// `isLeaving`: Die App geht in den Hintergrund. Wer nach jeder Änderung sichert, wartet dann nicht länger.
    static func runIfDue(context: ModelContext, isLeaving: Bool = false, now: Date = .now) async {
        guard isEnabled else { return }
        let waits = !(isLeaving && interval == .afterChange)
        if waits, let last = lastBackup, now.timeIntervalSince(last) < interval.seconds { return }
        do {
            try await performBackup(context: context, onlyIfChanged: true)
        } catch {
            print("Automatische Sicherung fehlgeschlagen: \(error.localizedDescription)")
        }
    }

    /// Schreibt eine Sicherung in den gewählten Ordner. Gelesen wird auf dem Hauptthread,
    /// umgewandelt und geschrieben im Hintergrund.
    static func performBackup(context: ModelContext, onlyIfChanged: Bool = false) async throws {
        let bookmark = defaults.data(forKey: SettingsKey.autoBackupBookmark)
        let archive = BackupService.makeArchive(context: context)
        let previous = defaults.string(forKey: fingerprintKey)
        let fileName = BackupService.exportFileName

        let outcome = try await Task.detached(priority: .utility) {
            try write(archive, bookmark: bookmark, fileName: fileName, previous: onlyIfChanged ? previous : nil)
        }.value

        if let renewed = outcome.renewedBookmark { defaults.set(renewed, forKey: SettingsKey.autoBackupBookmark) }
        defaults.set(outcome.fingerprint, forKey: fingerprintKey)
        defaults.set(Date.now.timeIntervalSince1970, forKey: SettingsKey.lastAutoBackup)
    }

    private struct Outcome: Sendable {
        var fingerprint: String
        var renewedBookmark: Data?
    }

    nonisolated private static func write(_ archive: BackupArchive, bookmark: Data?, fileName: String, previous: String?) throws -> Outcome {
        // Exportdatum weglassen, sonst sähe jede Sicherung neu aus.
        var comparable = archive
        comparable.exportedAt = Date(timeIntervalSince1970: 0)
        let fingerprint = Self.fingerprint(of: try comparable.encoded())
        if fingerprint == previous { return Outcome(fingerprint: fingerprint, renewedBookmark: nil) }

        guard let bookmark else {
            try FileManager.default.createDirectory(at: defaultFolder, withIntermediateDirectories: true)
            try archive.encoded().write(to: defaultFolder.appendingPathComponent(fileName), options: .atomic)
            prune(folder: defaultFolder)
            return Outcome(fingerprint: fingerprint, renewedBookmark: nil)
        }
        var isStale = false
        let folder: URL
        do {
            folder = try URL(resolvingBookmarkData: bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &isStale)
        } catch {
            throw AutoBackupError.folderUnavailable
        }
        let accessing = folder.startAccessingSecurityScopedResource()
        defer { if accessing { folder.stopAccessingSecurityScopedResource() } }
        let renewed = isStale
            ? try? folder.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
            : nil

        try coordinatedWrite(try archive.encoded(), to: folder.appendingPathComponent(fileName))
        prune(folder: folder)
        return Outcome(fingerprint: fingerprint, renewedBookmark: renewed)
    }

    /// Kurze, stabile Prüfsumme (FNV-1a) – nur zum Vergleichen, nicht zur Absicherung.
    nonisolated private static func fingerprint(of data: Data) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in data { hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01b3 }
        return String(hash, radix: 16) + "-\(data.count)"
    }

    nonisolated private static func coordinatedWrite(_ data: Data, to url: URL) throws {
        var coordinationError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { writeURL in
            do {
                try data.write(to: writeURL, options: .atomic)
            } catch {
                writeError = error
            }
        }
        if let error = coordinationError ?? writeError { throw error }
    }

    nonisolated private static func prune(folder: URL) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in RestorePlanner.filesToPrune(names, keep: keepCount) {
            let url = folder.appendingPathComponent(name)
            var error: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .forDeleting, error: &error) { deleteURL in
                try? FileManager.default.removeItem(at: deleteURL)
            }
        }
    }
}
