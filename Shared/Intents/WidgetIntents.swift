import AppIntents
import Foundation
import RestzeitCore
import UserNotifications
import WidgetKit

/// Konfiguration des Countdown-Widgets.
struct CountdownWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Countdown"
    static var description = IntentDescription(
        "Wähle den Eintrag, dessen Restzeit angezeigt wird. Ohne Auswahl erscheint der angeheftete bzw. nächste Eintrag."
    )

    @Parameter(title: "Eintrag")
    var item: ItemEntity?
}

/// Konfiguration des Listen-Widgets.
struct UpcomingWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Anstehend"
    static var description = IntentDescription("Zeigt die nächsten Einträge – optional gefiltert.")

    @Parameter(title: "Liste")
    var category: CategoryEntity?

    @Parameter(title: "Art", default: .all)
    var kind: KindFilterOption
}

/// Konfiguration des Widgets „Ablaufende Zeit“.
struct RunningTimeWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Ablaufende Zeit"
    static var description = IntentDescription(
        "Eine Sanduhr, deren Sand mit der Zeit ausläuft. Ohne Auswahl erscheint der angeheftete bzw. nächste Eintrag."
    )

    @Parameter(title: "Eintrag")
    var item: ItemEntity?
}

/// Wird von den Häkchen in Widgets ausgelöst.
///
/// Das Widget ändert die Datenbank nicht selbst: Die Aktion wird in eine Warteschlange im
/// App-Group-Container gelegt. Widgets zeigen sie sofort an, die App übernimmt sie beim
/// nächsten Start bzw. Aktivieren (inkl. Verlauf, iCloud-Sync und Erinnerungen).
struct CompleteItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Eintrag erledigen"
    static var description = IntentDescription("Markiert eine Aufgabe als erledigt.")
    static var isDiscoverable: Bool = false

    @Parameter(title: "Eintrag-ID")
    var itemID: String

    init() {}

    init(itemID: UUID) {
        self.itemID = itemID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: itemID) else { return .result() }
        await PendingActionQueue.enqueueCompletion(of: id)
        return .result()
    }
}

/// Gemeinsame Logik für Widget- und Kurzbefehl-Aktionen.
enum PendingActionQueue {
    static func enqueueCompletion(of id: UUID) async {
        let snapshot = SharedStore.currentSnapshot()
        guard let item = snapshot.items.first(where: { $0.id == id }),
              item.schedule.kind == .task, !item.schedule.isCompleted else { return }
        SharedStore.enqueue(PendingAction(itemID: id, kind: .complete, date: .now))
        await removeScheduledReminders(for: id)
        NotificationCenter.default.post(name: .restzeitPendingActionsChanged, object: nil)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Entfernt geplante Mitteilungen eines Eintrags (die App plant beim nächsten Start neu).
    static func removeScheduledReminders(for id: UUID) async {
        let center = UNUserNotificationCenter.current()
        let prefix = "rz.\(id.uuidString)."
        let identifiers = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
