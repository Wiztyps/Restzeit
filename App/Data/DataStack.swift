import CoreData
import Foundation
import SwiftData

/// Erzeugt die Datenbank. Mit eingerichtetem iCloud (siehe `Config/Restzeit.xcconfig`)
/// werden alle Daten automatisch in der privaten iCloud-Datenbank des Nutzers gespeichert –
/// nach einer Neuinstallation (gleiche Apple-ID) kommen sie von selbst zurück.
enum DataStack {
    static let shared: ModelContainer = makeContainer()

    /// Fehlermeldung, falls die Datenbank nicht geöffnet werden konnte.
    private(set) static var startupError: String?
    /// Läuft die iCloud-Synchronisation in diesem Build?
    private(set) static var isCloudSyncActive = false

    static var cloudKitContainerIdentifier: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "RZCloudKitContainer") as? String,
              !value.isEmpty, !value.contains("$(") else { return nil }
        return value
    }

    /// iCloud ist in diesem Build eingeschaltet (Schalter `RZ_ENABLE_CLOUDKIT`).
    static var isCloudKitConfigured: Bool {
        let flag = (Bundle.main.object(forInfoDictionaryKey: "RZCloudKitEnabled") as? String)?.uppercased()
        return flag == "YES" && cloudKitContainerIdentifier != nil
    }

    private static func makeContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: RestzeitSchemaV1.self)

        if isCloudKitConfigured, let identifier = cloudKitContainerIdentifier {
            let configuration = ModelConfiguration(
                "Restzeit",
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true,
                groupContainer: .none,
                cloudKitDatabase: .private(identifier)
            )
            do {
                let container = try ModelContainer(
                    for: schema,
                    migrationPlan: RestzeitMigrationPlan.self,
                    configurations: [configuration]
                )
                isCloudSyncActive = true
                return container
            } catch {
                print("iCloud-Datenbank nicht verfügbar, verwende lokale Datenbank: \(error)")
            }
        }

        let local = ModelConfiguration(
            "Restzeit",
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, migrationPlan: RestzeitMigrationPlan.self, configurations: [local])
        } catch {
            // Die vorhandene Datei wird nicht angetastet. Die App startet mit einem leeren
            // Zwischenspeicher und weist auf das Problem hin (Wiederherstellung aus Sicherung möglich).
            startupError = error.localizedDescription
            let memory = ModelConfiguration("Restzeit-Notfall", schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [memory])
            } catch {
                fatalError("Datenbank konnte nicht erstellt werden: \(error)")
            }
        }
    }
}

#if DEBUG
/// Nur in Builds aus Xcode: legt das vollständige iCloud-Schema an
/// (Einstellungen → Datensicherung & iCloud → Entwicklung).
///
/// CloudKit legt ein Feld in der Entwicklungsumgebung erst an, wenn ein Datensatz es
/// tatsächlich enthält. Felder, die beim Testen immer leer waren, fehlten sonst im Schema –
/// und nach „Deploy Schema Changes“ auch in der App-Store-Umgebung (Production), wo sie
/// nicht mehr von selbst entstehen. Die Synchronisierung solcher Einträge würde dann scheitern.
/// Deshalb vor jedem Deploy einmal ausführen.
///
/// Arbeitet mit einer eigenen, temporären Datenbankdatei; die Daten der App bleiben unberührt.
/// Läuft synchron und kann je nach Verbindung eine Weile dauern – nicht auf dem Main Thread aufrufen.
enum CloudKitSchemaSetup {
    struct SetupError: LocalizedError {
        let errorDescription: String?
    }

    private final class LoadResult: @unchecked Sendable {
        var error: Error?
    }

    static func run() throws {
        guard DataStack.isCloudKitConfigured, let identifier = DataStack.cloudKitContainerIdentifier else {
            throw SetupError(errorDescription: "iCloud ist in diesem Build nicht eingeschaltet (RZ_ENABLE_CLOUDKIT = YES in Config/Restzeit.xcconfig).")
        }
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: RestzeitSchemaV1.models) else {
            throw SetupError(errorDescription: "Das Datenmodell konnte nicht umgewandelt werden.")
        }

        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("CloudKitSchema-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let description = NSPersistentStoreDescription(url: folder.appendingPathComponent("Schema.store"))
        description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: identifier)
        // Synchron laden, damit die Datei bereit ist, bevor das Schema angelegt wird.
        description.shouldAddStoreAsynchronously = false

        let container = NSPersistentCloudKitContainer(name: "RestzeitSchema", managedObjectModel: model)
        container.persistentStoreDescriptions = [description]
        let result = LoadResult()
        container.loadPersistentStores { _, error in
            result.error = error
        }
        if let error = result.error {
            throw error
        }

        try container.initializeCloudKitSchema()

        for store in container.persistentStoreCoordinator.persistentStores {
            try container.persistentStoreCoordinator.remove(store)
        }
    }
}
#endif
