import BackgroundTasks
import Foundation
import RestzeitCore
import SwiftData
import WidgetKit

/// Alles, was aus den Daten abgeleitet wird: Widget-Schnappschuss, Mitteilungen, App-Symbol-Zahl.
@MainActor
enum DerivedData {
    static func refresh(context: ModelContext) async {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        writeWidgetSnapshot(items: items, categories: categories)
        await NotificationService.shared.reschedule(items: items)
        await NotificationService.shared.updateBadge(items: items)
    }

    static func writeWidgetSnapshot(items: [CountdownItem], categories: [ItemCategory]) {
        let widgetItems = items
            .filter { !$0.isCompleted }
            .map {
                WidgetItem(
                    id: $0.id,
                    title: $0.title,
                    symbolName: $0.symbolName,
                    colorHex: $0.displayColorHex,
                    categoryID: $0.category?.id,
                    isPinned: $0.isPinned,
                    schedule: $0.schedule
                )
            }
        let widgetCategories = categories.map {
            WidgetCategory(id: $0.id, name: $0.name, colorHex: $0.colorHex, symbolName: $0.symbolName)
        }
        let snapshot = WidgetSnapshot(
            generatedAt: .now,
            countdownStyle: AppFormat.countdownStyle,
            items: widgetItems,
            categories: widgetCategories
        )
        SharedStore.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
        // Siri und Kurzbefehle kennen damit die aktuellen Eintragsnamen.
        RestzeitShortcuts.updateAppShortcutParameters()
    }
}

/// Hintergrundaktualisierung: hält Mitteilungen, Widgets und die automatische Sicherung aktuell,
/// auch wenn die App länger nicht geöffnet wird.
enum BackgroundRefresh {
    /// Aus der Info.plist gelesen: Werkzeuge wie SideStore ändern beim Signieren die Bundle-ID,
    /// die erlaubte Kennung in `BGTaskSchedulerPermittedIdentifiers` bleibt aber gleich.
    static var identifier: String {
        if let permitted = Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String],
           let first = permitted.first, !first.isEmpty {
            return first
        }
        return (Bundle.main.bundleIdentifier ?? "restzeit") + ".refresh"
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    @MainActor
    static func run() async {
        schedule()
        let context = DataStack.shared.mainContext
        ItemActions.applyPendingActions(in: context)
        await DerivedData.refresh(context: context)
        _ = try? AutoBackup.runIfDue(context: context)
    }
}
