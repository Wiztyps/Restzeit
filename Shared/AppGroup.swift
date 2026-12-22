import Foundation
import RestzeitCore

/// Gemeinsamer Speicher von App und Widgets (App Group).
///
/// Die Kennung kommt aus der Info.plist (`RZAppGroupIdentifier`), die wiederum aus
/// `Config/Restzeit.xcconfig` befüllt wird. Ist keine App Group verfügbar, fällt alles
/// auf den eigenen Container der App zurück – die App funktioniert dann vollständig,
/// nur Widgets sehen keine Daten.
enum AppGroup {
    static let identifier: String? = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "RZAppGroupIdentifier") as? String,
              !value.isEmpty, !value.contains("$(") else { return nil }
        return value
    }()

    static var containerURL: URL? {
        guard let identifier else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    static var isAvailable: Bool { containerURL != nil }

    /// Gemeinsame Einstellungen (z. B. Darstellung der Restzeit für Widgets).
    static let defaults: UserDefaults = {
        if isAvailable, let identifier, let shared = UserDefaults(suiteName: identifier) {
            return shared
        }
        return .standard
    }()

    /// Ordner für gemeinsame Dateien.
    static var directory: URL {
        if let url = containerURL { return url }
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }
}

/// Austausch zwischen App, Widgets und der Teilen-Funktion.
///
/// - Schnappschuss: Datenstand für Widgets, geschrieben von der App.
/// - Aktionen: Häkchen aus Widgets, die die App beim nächsten Öffnen übernimmt.
/// - Posteingang: geteilte Einträge, die ebenfalls die App übernimmt.
enum SharedStore {
    static var snapshotURL: URL { AppGroup.directory.appendingPathComponent("widget-snapshot.json") }
    static var pendingActionsURL: URL { AppGroup.directory.appendingPathComponent("pending-actions.json") }
    static var inboxURL: URL { AppGroup.directory.appendingPathComponent("inbox.json") }

    static func loadSnapshot() -> WidgetSnapshot {
        guard let data = try? Data(contentsOf: snapshotURL),
              var snapshot = try? WidgetSnapshot.decode(data) else { return .empty }
        for index in snapshot.items.indices {
            snapshot.items[index].symbolName = SymbolCatalog.current(snapshot.items[index].symbolName)
        }
        return snapshot
    }

    static func saveSnapshot(_ snapshot: WidgetSnapshot) {
        guard let data = try? snapshot.encoded() else { return }
        try? data.write(to: snapshotURL, options: .atomic)
    }

    /// Schnappschuss inklusive allem, was die App noch nicht übernommen hat.
    static func currentSnapshot() -> WidgetSnapshot {
        loadSnapshot().adding(inbox(), fallbackColorHex: ColorPalette.brandHex).applying(pendingActions(), calendar: AppFormat.calendar)
    }

    // MARK: Aktionen aus Widgets

    static func pendingActions() -> [PendingAction] {
        read(pendingActionsURL).map(PendingAction.decode) ?? []
    }

    static func enqueue(_ action: PendingAction) {
        update(pendingActionsURL) { data in
            var actions = data.map(PendingAction.decode) ?? []
            actions.append(action)
            return try? PendingAction.encode(actions)
        }
    }

    /// Liefert alle offenen Aktionen und leert die Warteschlange.
    static func takePendingActions() -> [PendingAction] {
        take(pendingActionsURL).map(PendingAction.decode) ?? []
    }

    // MARK: Posteingang (Teilen, Kurzbefehle)

    static func inbox() -> [InboxEntry] {
        read(inboxURL).map(InboxEntry.decode) ?? []
    }

    static func enqueue(_ entry: InboxEntry) {
        update(inboxURL) { data in
            var entries = data.map(InboxEntry.decode) ?? []
            entries.append(entry)
            return try? InboxEntry.encode(entries)
        }
    }

    static func takeInbox() -> [InboxEntry] {
        take(inboxURL).map(InboxEntry.decode) ?? []
    }

    // MARK: Dateizugriff, zwischen den Prozessen abgestimmt

    private static func read(_ url: URL) -> Data? {
        // Ohne Datei gibt es nichts abzustimmen (spart Zeit beim Start).
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        var result: Data?
        coordinate(url, writing: false) { result = try? Data(contentsOf: $0) }
        return result
    }

    private static func update(_ url: URL, _ change: (Data?) -> Data?) {
        coordinate(url, writing: true) { target in
            if let data = change(try? Data(contentsOf: target)) {
                try? data.write(to: target, options: .atomic)
            }
        }
    }

    private static func take(_ url: URL) -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        var result: Data?
        coordinate(url, writing: true) { target in
            result = try? Data(contentsOf: target)
            try? FileManager.default.removeItem(at: target)
        }
        return result
    }

    private static func coordinate(_ url: URL, writing: Bool, _ body: (URL) -> Void) {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var error: NSError?
        var didRun = false
        if writing {
            coordinator.coordinate(writingItemAt: url, options: [], error: &error) { target in
                didRun = true
                body(target)
            }
        } else {
            coordinator.coordinate(readingItemAt: url, options: [], error: &error) { target in
                didRun = true
                body(target)
            }
        }
        if !didRun { body(url) }
    }
}

extension Notification.Name {
    /// Wird gesendet, wenn ein Kurzbefehl oder Widget eine Aktion in die Warteschlange gelegt hat.
    static let restzeitPendingActionsChanged = Notification.Name("RestzeitPendingActionsChanged")
}
