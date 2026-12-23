import AppIntents
import Foundation
import RestzeitCore
import SwiftData

// Titel und Sätze, die iOS selbst anzeigt oder erkennt, stehen in den String-Katalogen
// (Localizable.xcstrings und AppShortcuts.xcstrings). Antworten folgen der Sprache der App.

/// Öffnet die Datenbank und übernimmt, was Widgets und die Teilen-Funktion hinterlassen haben.
@MainActor
private func preparedContext() async -> ModelContext {
    AppSettings.registerDefaults()
    LanguageChoice.apply()
    let context = await DataStack.open().mainContext
    // Läuft die App nur im Hintergrund, ist hier noch nichts gestartet.
    DataCoordinator.shared.start(context: context)
    ItemActions.applyPendingActions(in: context)
    ItemActions.applyInbox(in: context)
    return context
}

/// Neuer Eintrag per Siri: „Neuer Eintrag in Taskpilot“, danach frei sprechen.
/// Datum, Uhrzeit, Wiederholung, Ort und Liste werden aus dem Gesagten erkannt.
struct NewEntryIntent: AppIntent {
    static var title: LocalizedStringResource = "Neuer Eintrag"
    static var description = IntentDescription(
        "Notiert eine Aufgabe oder ein Ereignis. Datum, Uhrzeit, Ort und Wiederholung erkennt die App aus dem Text, zum Beispiel „Zahnarzt am 5. Januar um 10 Uhr“."
    )

    @Parameter(title: "Text", requestValueDialog: "Was soll ich notieren?")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$text) notieren")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = await preparedContext()
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        let now = Date.now
        let calendar = AppFormat.calendar
        let entry = SmartParser.quick(text, now: now, calendar: calendar, lists: categories.map(\.name))
        let item = ItemActions.create(
            from: entry,
            category: CategoryMatcher.match(entry.listName, in: categories),
            space: AppSettings.workspace == .work ? Workspace.work.rawValue : "",
            in: context
        )
        await MirrorService.shared.sync(context: context)
        await DerivedData.refresh(context: context)
        let title = item.title
        guard item.hasDueDate else {
            return .result(dialog: "\(L("Notiert: \(title).", "Noted: \(title)."))")
        }
        let date = AppFormat.dates.dueText(item.dueDate, isAllDay: item.isAllDay)
        let rest = Countdown.phrase(for: item.schedule, now: now, calendar: calendar, workdays: item.workdays(in: AppSettings.workdays))
        return .result(dialog: "\(L("Notiert: \(title), \(date), \(rest).", "Noted: \(title), \(date), \(rest)."))")
    }
}

/// Öffnet das Schreibfeld und hört sofort zu, z. B. über die Aktionstaste.
struct DictateEntryIntent: AppIntent {
    static var title: LocalizedStringResource = "Eintrag einsprechen"
    static var description = IntentDescription("Öffnet die App und hört sofort zu.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.showQuickEntry(dictating: true)
        return .result()
    }
}

/// „Was steht an?“ – liest die nächsten Einträge vor (Siri, Kurzbefehle, Spotlight).
struct ShowUpcomingIntent: AppIntent {
    static var title: LocalizedStringResource = "Was steht an?"
    static var description = IntentDescription("Nennt die nächsten offenen Aufgaben und Ereignisse und wie viel Zeit noch bleibt.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = await preparedContext()
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        let now = Date.now
        let calendar = AppFormat.calendar
        let hidden = AppSettings.hiddenLists
        let workdays = AppSettings.workdays
        let upcoming = items
            .filter { $0.hasDueDate && !hidden.hides($0) && $0.schedule.isActive(now: now, calendar: calendar) }
            .sorted { $0.effectiveDueDate(now: now) < $1.effectiveDueDate(now: now) }
            .prefix(3)

        guard !upcoming.isEmpty else {
            return .result(dialog: "\(L("Es steht nichts an.", "Nothing is coming up."))")
        }
        let lines = upcoming.map { item in
            "\(item.title): \(Countdown.phrase(for: item.schedule, now: now, calendar: calendar, workdays: item.workdays(in: workdays)))"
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
        let context = await preparedContext()
        guard let model = ItemActions.item(with: item.id, in: context) else {
            return .result(dialog: "\(L("Diesen Eintrag gibt es nicht mehr.", "This entry no longer exists."))")
        }
        let title = model.title
        guard model.kind == .task else {
            return .result(dialog: "\(L("„\(title)“ ist ein Ereignis und kann nicht abgehakt werden.", "“\(title)” is an event and cannot be checked off."))")
        }
        let isAllDay = model.isAllDay
        guard let outcome = ItemActions.complete(model, in: context) else {
            return .result(dialog: "\(L("„\(title)“ ist bereits erledigt.", "“\(title)” is already done."))")
        }
        await MirrorService.shared.sync(context: context)
        await DerivedData.refresh(context: context)
        guard let next = outcome.nextDueDate else {
            return .result(dialog: "\(L("„\(title)“ ist erledigt.", "“\(title)” is done."))")
        }
        let nextText = AppFormat.dates.dueText(next, isAllDay: isAllDay)
        return .result(dialog: "\(L("„\(title)“ ist erledigt. Nächster Termin: \(nextText).", "“\(title)” is done. Next date: \(nextText)."))")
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
            intent: NewEntryIntent(),
            phrases: [
                "Neuer Eintrag in \(.applicationName)",
                "Neue Aufgabe in \(.applicationName)",
                "Erinnere mich mit \(.applicationName)",
                "Notiere in \(.applicationName)"
            ],
            shortTitle: "Neuer Eintrag",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: DictateEntryIntent(),
            phrases: [
                "Eintrag einsprechen in \(.applicationName)"
            ],
            shortTitle: "Einsprechen",
            systemImageName: "mic"
        )
        AppShortcut(
            intent: ShowUpcomingIntent(),
            phrases: [
                "Was steht an in \(.applicationName)",
                "Zeige meine Termine in \(.applicationName)",
                "\(.applicationName) Übersicht"
            ],
            shortTitle: "Was steht an?",
            systemImageName: "checklist"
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
