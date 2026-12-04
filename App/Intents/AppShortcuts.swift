import AppIntents
import Foundation
import RestzeitCore
import SwiftData

/// „Was steht an?“ – liest die nächsten Einträge vor (Siri, Kurzbefehle, Spotlight).
struct ShowUpcomingIntent: AppIntent {
    static var title: LocalizedStringResource = "Was steht an?"
    static var description = IntentDescription("Nennt die nächsten offenen Aufgaben und Ereignisse mit ihrer Restzeit.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = DataStack.shared.mainContext
        ItemActions.applyPendingActions(in: context)
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        let now = Date.now
        let calendar = AppFormat.calendar
        let upcoming = items
            .filter { $0.schedule.isActive(now: now, calendar: calendar) }
            .sorted { $0.effectiveDueDate(now: now) < $1.effectiveDueDate(now: now) }
            .prefix(3)

        guard !upcoming.isEmpty else {
            return .result(dialog: "Es steht nichts an.")
        }
        let lines = upcoming.map { item in
            "\(item.title): \(Countdown.phrase(for: item.schedule, now: now, calendar: calendar))"
        }
        let text = lines.joined(separator: ". ")
        return .result(dialog: "\(text).")
    }
}

/// Erledigt eine Aufgabe per Siri oder Kurzbefehl.
struct CompleteTaskShortcutIntent: AppIntent {
    static var title: LocalizedStringResource = "Aufgabe erledigen"
    static var description = IntentDescription("Markiert eine Aufgabe als erledigt. Wiederkehrende Aufgaben erhalten ihren nächsten Termin.")

    @Parameter(title: "Aufgabe")
    var item: ItemEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$item) erledigen")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = DataStack.shared.mainContext
        ItemActions.applyPendingActions(in: context)
        let targetID = item.id
        let descriptor = FetchDescriptor<CountdownItem>(predicate: #Predicate { $0.id == targetID })
        guard let model = try? context.fetch(descriptor).first else {
            return .result(dialog: "Diesen Eintrag gibt es nicht mehr.")
        }
        guard model.kind == .task else {
            return .result(dialog: "„\(model.title)“ ist ein Ereignis und kann nicht abgehakt werden.")
        }
        let title = model.title
        let isAllDay = model.isAllDay
        guard let outcome = ItemActions.complete(model, in: context) else {
            return .result(dialog: "„\(title)“ ist bereits erledigt.")
        }
        await DerivedData.refresh(context: context)
        if let next = outcome.nextDueDate {
            let nextText = AppFormat.dates.dueText(next, isAllDay: isAllDay)
            return .result(dialog: "„\(title)“ ist erledigt. Nächster Termin: \(nextText).")
        }
        return .result(dialog: "„\(title)“ ist erledigt.")
    }
}

/// Öffnet die App beim Eintrag.
struct OpenItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Eintrag öffnen"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Eintrag")
    var item: ItemEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.open(itemID: item.id)
        return .result()
    }
}

struct RestzeitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ShowUpcomingIntent(),
            phrases: [
                "Was steht an in \(.applicationName)",
                "Zeige meine Restzeiten in \(.applicationName)",
                "\(.applicationName) Übersicht"
            ],
            shortTitle: "Was steht an?",
            systemImageName: "hourglass"
        )
        AppShortcut(
            intent: CompleteTaskShortcutIntent(),
            phrases: [
                "Erledige \(\.$item) in \(.applicationName)",
                "\(.applicationName) \(\.$item) erledigt"
            ],
            shortTitle: "Aufgabe erledigen",
            systemImageName: "checkmark.circle"
        )
        AppShortcut(
            intent: OpenItemIntent(),
            phrases: [
                "Öffne \(\.$item) in \(.applicationName)"
            ],
            shortTitle: "Eintrag öffnen",
            systemImageName: "arrow.up.forward.app"
        )
    }
}
