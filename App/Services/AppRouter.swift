import Foundation
import Observation

enum TabID: Hashable {
    case overview
    case calendar
    case statistics
    case settings
}

enum Route: Hashable {
    case item(UUID)
}

/// Eine von außen geöffnete Kalenderdatei (.ics), z. B. aus Mail oder Dateien.
struct IncomingFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// Navigation der App – auch aus Mitteilungen, Widgets und Deep Links (`restzeit://…`).
@MainActor
@Observable
final class AppRouter {
    static let shared = AppRouter()

    var selectedTab: TabID = .overview
    var overviewPath: [Route] = []
    var calendarPath: [Route] = []
    var showingNewItem = false
    var showingImport = false
    var incomingFile: IncomingFile?

    /// Öffnet die Detailansicht eines Eintrags.
    func open(itemID: UUID) {
        selectedTab = .overview
        overviewPath = [.item(itemID)]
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
            selectedTab = .overview
            showingNewItem = true
        case "import":
            selectedTab = .overview
            showingImport = true
        default:
            selectedTab = .overview
            overviewPath = []
        }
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
