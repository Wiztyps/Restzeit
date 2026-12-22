import RestzeitCore
import SwiftUI
import UIKit
import WidgetKit

/// Einstieg der Teilen-Funktion: „Teilen“ in einer anderen App, dann „Restzeit“.
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        AppGroup.defaults.register(defaults: ReminderDefaults.registered)
        LanguageChoice.apply()

        let root = ShareView(
            model: model,
            onCancel: { [weak self] in self?.extensionContext?.cancelRequest(withError: CocoaError(.userCancelled)) },
            onAdd: { [weak self] in self?.add() }
        )
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        Task { await model.load(items) }
    }

    private func add() {
        Task {
            await model.save()
            extensionContext?.completeRequest(returningItems: nil)
        }
    }
}

/// Entwurf, wie er in der Teilen-Ansicht bearbeitet wird.
struct ShareDraft: Identifiable {
    let id = UUID()
    var entry: ParsedEntry
    var isIncluded = true
    var hasDate: Bool
    var date: Date

    init(entry: ParsedEntry) {
        self.entry = entry
        hasDate = entry.date != nil
        let calendar = AppFormat.calendar
        date = entry.date ?? calendar.noon(of: calendar.date(byAdding: .day, value: 1, to: .now) ?? .now)
    }

    /// Eintrag mit den Änderungen aus der Ansicht.
    var final: ParsedEntry {
        var result = entry
        result.title = entry.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if hasDate {
            result.date = entry.isAllDay ? AppFormat.calendar.noon(of: date) : date
        } else {
            result.date = nil
            result.rule = .once
        }
        return result
    }
}

@MainActor
@Observable
final class ShareModel {
    private(set) var isLoading = true
    var drafts: [ShareDraft] = []
    var categoryID: UUID?
    let categories = SharedStore.loadSnapshot().categories

    func load(_ items: [NSExtensionItem]) async {
        drafts = await ShareReader.entries(from: items).map(ShareDraft.init)
        isLoading = false
    }

    var chosen: [ShareDraft] {
        drafts.filter { $0.isIncluded && !$0.entry.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// Legt die Einträge in den Posteingang. Die App übernimmt sie beim nächsten Öffnen, Widgets zeigen sie sofort.
    func save() async {
        let defaults = AppGroup.defaults
        let isWork = defaults.bool(forKey: SharedKey.workspacesEnabled) && defaults.string(forKey: SharedKey.workspace) == Workspace.work.rawValue
        for draft in chosen {
            let entry = InboxEntry(createdAt: .now, parsed: draft.final, categoryID: categoryID, space: isWork ? Workspace.work.rawValue : "")
            SharedStore.enqueue(entry)
            await NotificationRequests.schedule(entry)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
