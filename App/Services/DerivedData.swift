import BackgroundTasks
import CoreData
import EventKit
import Foundation
import Observation
import RestzeitCore
import SwiftData
import UIKit
import WidgetKit

/// Alles, was aus den Daten abgeleitet wird: Widget-Schnappschuss, Mitteilungen, App-Symbol-Zahl, Countdown auf dem
/// Sperrbildschirm und iPhone-Suche.
@MainActor
enum DerivedData {
    static func refresh(context: ModelContext) async {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        writeWidgetSnapshot(items: items, categories: categories)
        // Alles vorab in Werte übersetzen: Während der Wartezeiten darunter kann ein Eintrag gelöscht werden, und wer dann
        // noch auf ihn zugreift, bringt die App zum Absturz.
        let reminders = NotificationService.inputs(items)
        let badge = NotificationService.badgeCount(items)
        let countdowns = LiveCountdown.candidates(items)
        let entries = SearchIndex.entries(items)
        await NotificationService.shared.reschedule(reminders)
        await NotificationService.shared.updateBadge(badge)
        await LiveCountdown.refresh(countdowns)
        await SearchIndex.update(entries)
    }

    private static var lastSnapshot: WidgetSnapshot?

    static func snapshot(items: [CountdownItem], categories: [ItemCategory]) -> WidgetSnapshot {
        let workdays = AppSettings.workdays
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
                    schedule: $0.schedule,
                    priority: $0.priority,
                    workdays: $0.workdays(in: workdays)
                )
            }
        let widgetCategories = categories.map {
            WidgetCategory(id: $0.id, name: $0.name, colorHex: $0.colorHex, symbolName: $0.symbolName)
        }
        return WidgetSnapshot(
            generatedAt: .now,
            countdownStyle: AppFormat.countdownStyle,
            items: widgetItems,
            categories: widgetCategories,
            styleID: "\(AppTheme.selected.id.rawValue)-\(L10n.language.rawValue)",
            hiddenLists: AppSettings.hiddenLists.raw
        )
    }

    static func writeWidgetSnapshot(items: [CountdownItem], categories: [ItemCategory]) {
        var snapshot = Self.snapshot(items: items, categories: categories)
        // Hat sich nichts geändert, brauchen Widgets auch nicht neu zu laden (spart Akku und Startzeit).
        if var last = lastSnapshot {
            last.generatedAt = snapshot.generatedAt
            if last == snapshot { return }
        }
        lastSnapshot = snapshot
        snapshot.generatedAt = .now
        SharedStore.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
        // Siri und Kurzbefehle kennen damit die aktuellen Eintragsnamen.
        RestzeitShortcuts.updateAppShortcutParameters()
    }
}

/// Einträge, die gerade erst angelegt wurden. Sie stehen in der Übersicht oben, bis die Ansicht
/// gewechselt wird, und reihen sich dann ein.
@MainActor
@Observable
final class FreshItems {
    static let shared = FreshItems()
    private(set) var ids: [UUID] = []

    func add(_ id: UUID) {
        ids.removeAll { $0 == id }
        ids.append(id)
    }

    func remove(_ id: UUID) {
        if ids.contains(id) { ids.removeAll { $0 == id } }
    }

    func settle() {
        if !ids.isEmpty { ids = [] }
    }
}

/// Etwas zusätzliche Zeit nach dem Verlassen der App. Wird sie knapp, meldet iOS das vorher; wer dann nicht
/// abgibt, wird beendet.
@MainActor
private final class BackgroundGrace {
    private var id = UIBackgroundTaskIdentifier.invalid

    func begin() {
        id = UIApplication.shared.beginBackgroundTask(withName: "Restzeit") { self.end() }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}

/// Reagiert auf Änderungen an den Daten und verteilt die Folgearbeiten so, dass die Oberfläche frei bleibt.
///
/// Beim Start läuft nur das Nötigste sofort (Häkchen aus Widgets, geteilte Einträge). Alles andere –
/// Aufräumen, Mitteilungen, Kalenderabgleich, Sicherung – folgt, wenn der erste Bildschirm steht.
@MainActor
final class DataCoordinator {
    static let shared = DataCoordinator()

    private var context: ModelContext?
    private var refreshTask: Task<Void, Never>?
    private var mirrorTask: Task<Void, Never>?
    /// Holt alle paar Minuten Neues, solange die App offen ist.
    private var heartbeat: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var needsMaintenance = true

    /// Einmal nach dem Öffnen der Datenbank aufrufen.
    func start(context: ModelContext) {
        guard self.context == nil else { return }
        self.context = context
        let center = NotificationCenter.default
        // Änderungen von anderen Geräten (iCloud) kommen ohne eigenes Zutun an.
        observers.append(center.addObserver(forName: .NSPersistentStoreRemoteChange, object: nil, queue: .main) { _ in
            Task { @MainActor in DataCoordinator.shared.storeChangedRemotely() }
        })
        observers.append(center.addObserver(forName: .EKEventStoreChanged, object: nil, queue: .main) { _ in
            Task { @MainActor in DataCoordinator.shared.calendarChanged() }
        })
        observers.append(center.addObserver(forName: .restzeitPendingActionsChanged, object: nil, queue: .main) { _ in
            Task { @MainActor in
                if let context = DataCoordinator.shared.context { ItemActions.applyPendingActions(in: context) }
            }
        })
    }

    /// App wurde geöffnet oder wieder in den Vordergrund geholt.
    func activate(toasts: ToastCenter) {
        guard let context else { return }
        let applied = ItemActions.applyPendingActions(in: context)
        let shared = ItemActions.applyInbox(in: context)
        if shared > 0 {
            toasts.show(
                shared == 1 ? L("1 Eintrag übernommen", "1 entry added") : L("\(shared) Einträge übernommen", "\(shared) entries added"),
                systemImage: "tray.and.arrow.down.fill"
            )
        } else if applied > 0 {
            toasts.show(applied == 1
                        ? L("1 Häkchen aus dem Widget übernommen", "1 checkmark from the widget applied")
                        : L("\(applied) Häkchen aus dem Widget übernommen", "\(applied) checkmarks from the widget applied"))
        }
        scheduleRefresh(after: .milliseconds(900))
        scheduleMirror(after: .milliseconds(1200), refreshingAccounts: true)
        heartbeat?.cancel()
        heartbeat = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(300))
                guard !Task.isCancelled else { return }
                await MirrorService.shared.sync(context: context, refreshingAccounts: true)
            }
        }
    }

    /// Zum Aktualisieren nach unten gezogen.
    func refreshNow() async {
        guard let context else { return }
        await MirrorService.shared.sync(context: context, refreshingAccounts: true)
        // Kurz stehen lassen: Was die Server noch liefern, trifft meist gleich darauf ein.
        try? await Task.sleep(for: .milliseconds(700))
    }

    func enterBackground() {
        guard let context else { return }
        FreshItems.shared.settle()
        BackgroundRefresh.schedule()
        heartbeat?.cancel()
        // Ausstehende Folgearbeiten noch erledigen, solange iOS der App Zeit gibt.
        let grace = BackgroundGrace()
        grace.begin()
        Task {
            refreshTask?.cancel()
            mirrorTask?.cancel()
            // Gerade Angelegtes soll auch dann im Kalender stehen, wenn die App sofort wieder zugeht.
            await MirrorService.shared.sync(context: context)
            await DerivedData.refresh(context: context)
            await AutoBackup.runIfDue(context: context, isLeaving: true)
            grace.end()
        }
    }

    /// Wird nach jedem Speichern aufgerufen.
    func dataChanged() {
        scheduleRefresh(after: .milliseconds(700))
        scheduleMirror(after: .milliseconds(1200))
    }

    private func storeChangedRemotely() {
        needsMaintenance = true
        scheduleRefresh(after: .seconds(2))
    }

    private func calendarChanged() {
        // Eigene Schreibvorgänge melden sich auch hier. Dann später noch einmal nachsehen.
        scheduleMirror(after: MirrorService.shared.isWriting ? .seconds(4) : .milliseconds(800))
    }

    private func scheduleRefresh(after delay: Duration) {
        guard let context else { return }
        refreshTask?.cancel()
        refreshTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            if needsMaintenance {
                needsMaintenance = false
                Maintenance.removeDuplicates(in: context)
            }
            await DerivedData.refresh(context: context)
            guard !Task.isCancelled else { return }
            await AutoBackup.runIfDue(context: context)
        }
    }

    private func scheduleMirror(after delay: Duration, refreshingAccounts: Bool = false) {
        guard let context, MirrorService.shared.isConfigured else { return }
        mirrorTask?.cancel()
        mirrorTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await MirrorService.shared.sync(context: context, refreshingAccounts: refreshingAccounts)
        }
    }
}

/// Hintergrundaktualisierung: hält Mitteilungen, Widgets, Kalenderabgleich und die automatische
/// Sicherung aktuell, auch wenn die App länger nicht geöffnet wird. Den Zeitpunkt bestimmt iOS.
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

    @MainActor
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        // Wer den Kalender abgleicht, möchte Neues früher sehen.
        let hours: TimeInterval = MirrorService.shared.isConfigured ? 0.5 : 6
        var date = Date(timeIntervalSinceNow: hours * 3600)
        // Damit der Countdown auf dem Sperrbildschirm nach dem Termin nicht stehen bleibt
        if let countdown = LiveCountdown.nextRefresh { date = min(date, countdown) }
        request.earliestBeginDate = date
        try? BGTaskScheduler.shared.submit(request)
    }

    @MainActor
    static func run() async {
        schedule()
        let context = await DataStack.open().mainContext
        ItemActions.applyPendingActions(in: context)
        ItemActions.applyInbox(in: context)
        await MirrorService.shared.sync(context: context)
        await DerivedData.refresh(context: context)
        await AutoBackup.runIfDue(context: context)
    }
}
