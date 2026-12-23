import Foundation
import Observation
import RestzeitCore

enum TabID: Hashable {
    case overview
    case calendar
    case statistics
    case settings
    /// Nur im versteckten Modus.
    case rewards
}

enum Route: Hashable {
    case item(UUID)
    /// Kennzahl, Kachel oder eigene Liste.
    case list(ListScope)
}

/// Auswahl hinter den Kennzahlen und Kacheln der Übersicht.
enum ListScope: Hashable {
    case today, overdue, week, scheduled, unscheduled, all, completed
    case category(UUID)
}

/// Seiten der Einstellungen.
enum SettingsRoute: Hashable {
    case appearance, sync, syncSelection, lists, notifications, backup, trash, widgets, about, statistics, rewardRules
}

/// Eine von außen geöffnete Kalenderdatei (.ics), z. B. aus Mail oder Dateien.
struct IncomingFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// Vorgaben für einen neuen Eintrag (z. B. aus der Schnelleingabe übernommen).
struct NewItemRequest: Identifiable {
    let id = UUID()
    var parsed: ParsedEntry?
    var categoryID: UUID?
    var date: Date?
}

/// Schreibfeld für schnelle Einträge.
struct QuickEntryRequest: Identifiable {
    let id = UUID()
    /// Sofort zuhören statt Tastatur.
    var startsDictation = false
    var categoryID: UUID?
}

/// Navigation der App – auch aus Mitteilungen, Widgets und Deep Links (`restzeit://…`).
@MainActor
@Observable
final class AppRouter {
    static let shared = AppRouter()

    var selectedTab: TabID = .overview
    var overviewPath: [Route] = []
    var calendarPath: [Route] = []
    var settingsPath: [SettingsRoute] = []
    var newItem: NewItemRequest?
    var quickEntry: QuickEntryRequest?
    /// Aufgabe, für die gerade ein anderes Datum gewählt wird.
    var postponing: CountdownItem?
    var showingImport = false
    /// Neuigkeiten, einmal nach einem Update.
    var showingNews = false
    /// Angebot, Kalender und Erinnerungen zu verbinden.
    var showingConnectOffer = false
    /// Spielmodus gerade freigeschaltet.
    var showingHannahReveal = false
    var incomingFile: IncomingFile?

    /// Die Übersicht steht offen da, nichts liegt darüber.
    var isIdle: Bool {
        quickEntry == nil && newItem == nil && postponing == nil && incomingFile == nil && !showingImport && !showingNews
            && !showingConnectOffer && !showingHannahReveal && overviewPath.isEmpty && selectedTab == .overview
    }

    /// Öffnet die Detailansicht eines Eintrags.
    func open(itemID: UUID) {
        dismissSheets()
        selectedTab = .overview
        overviewPath = [.item(itemID)]
    }

    func openSettings(_ route: SettingsRoute) {
        selectedTab = .settings
        settingsPath = [route]
    }

    /// Öffnet das Schreibfeld (Widgets, Kurzbefehle).
    func showQuickEntry(dictating: Bool = false) {
        dismissSheets()
        selectedTab = .overview
        quickEntry = QuickEntryRequest(startsDictation: dictating)
    }

    func addItem(category: UUID? = nil, date: Date? = nil) {
        newItem = NewItemRequest(categoryID: category, date: date)
    }

    func handle(url: URL) {
        if url.isFileURL {
            if url.pathExtension.lowercased() == "ics" {
                incomingFile = IncomingFile(url: url)
            }
            return
        }
        guard url.scheme?.lowercased() == "restzeit" else { return }
        switch url.host?.lowercased() {
        case "item":
            if let id = UUID(uuidString: url.lastPathComponent) {
                open(itemID: id)
            }
        case "new":
            showQuickEntry()
        case "import":
            selectedTab = .overview
            showingImport = true
        default:
            selectedTab = .overview
            overviewPath = []
        }
    }

    private func dismissSheets() {
        newItem = nil
        quickEntry = nil
        postponing = nil
        showingImport = false
        showingNews = false
        showingConnectOffer = false
        showingHannahReveal = false
    }
}

/// Kurze Rückmeldungen am unteren Bildschirmrand, optional mit „Rückgängig“.
@MainActor
@Observable
final class ToastCenter {
    static let shared = ToastCenter()

    struct Toast: Identifiable {
        let id = UUID()
        let message: String
        let systemImage: String
        let actionTitle: String?
        let action: (@MainActor () -> Void)?
    }

    private(set) var current: Toast?
    @ObservationIgnored private var dismissTask: Task<Void, Never>?

    func show(
        _ message: String,
        systemImage: String = "checkmark.circle.fill",
        actionTitle: String? = nil,
        action: (@MainActor () -> Void)? = nil
    ) {
        dismissTask?.cancel()
        let toast = Toast(message: message, systemImage: systemImage, actionTitle: actionTitle, action: action)
        current = toast
        let toastID = toast.id
        let seconds: Double = action == nil ? 3 : 5
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            if self?.current?.id == toastID {
                self?.current = nil
            }
        }
    }

    func performAction() {
        let action = current?.action
        dismiss()
        action?()
    }

    func dismiss() {
        dismissTask?.cancel()
        current = nil
    }
}
