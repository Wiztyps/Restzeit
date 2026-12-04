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

/// Austausch zwischen App und Widgets: Datenschnappschuss und Widget-Aktionen.
enum SharedStore {
    static var snapshotURL: URL { AppGroup.directory.appendingPathComponent("widget-snapshot.json") }
    static var pendingActionsURL: URL { AppGroup.directory.appendingPathComponent("pending-actions.json") }

    static func loadSnapshot() -> WidgetSnapshot {
        guard let data = try? Data(contentsOf: snapshotURL),
              let snapshot = try? WidgetSnapshot.decode(data) else { return .empty }
        return snapshot
    }

    static func saveSnapshot(_ snapshot: WidgetSnapshot) {
        guard let data = try? snapshot.encoded() else { return }
        try? data.write(to: snapshotURL, options: .atomic)
    }

    /// Schnappschuss inklusive noch nicht übernommener Widget-Aktionen.
    static func currentSnapshot() -> WidgetSnapshot {
        loadSnapshot().applying(pendingActions(), calendar: AppFormat.calendar)
    }

    // MARK: Widget-Aktionen (prozessübergreifend koordiniert)

    static func pendingActions() -> [PendingAction] {
        var result: [PendingAction] = []
        coordinate(writing: false) { url in
            if let data = try? Data(contentsOf: url) { result = PendingAction.decode(data) }
        }
        return result
    }

    static func enqueue(_ action: PendingAction) {
        coordinate(writing: true) { url in
            var actions = (try? Data(contentsOf: url)).map(PendingAction.decode) ?? []
            actions.append(action)
            if let data = try? PendingAction.encode(actions) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    /// Liefert alle offenen Aktionen und leert die Warteschlange.
    static func takePendingActions() -> [PendingAction] {
        var result: [PendingAction] = []
        coordinate(writing: true) { url in
            if let data = try? Data(contentsOf: url) { result = PendingAction.decode(data) }
            try? FileManager.default.removeItem(at: url)
        }
        return result
    }

    private static func coordinate(writing: Bool, _ body: (URL) -> Void) {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var error: NSError?
        var didRun = false
        if writing {
            coordinator.coordinate(writingItemAt: pendingActionsURL, options: [], error: &error) { url in
                didRun = true
                body(url)
            }
        } else {
            coordinator.coordinate(readingItemAt: pendingActionsURL, options: [], error: &error) { url in
                didRun = true
                body(url)
            }
        }
        if !didRun { body(pendingActionsURL) }
    }
}

extension Notification.Name {
    /// Wird gesendet, wenn ein Kurzbefehl oder Widget eine Aktion in die Warteschlange gelegt hat.
    static let restzeitPendingActionsChanged = Notification.Name("RestzeitPendingActionsChanged")
}
