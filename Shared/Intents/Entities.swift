import AppIntents
import Foundation
import RestzeitCore

// Texte, die iOS selbst anzeigt (Widget-Einstellungen, Kurzbefehle), kommen aus den
// String-Katalogen und folgen der Sprache des iPhones, nicht der Spracheinstellung der App.

// MARK: - Eintrag

/// Ein Eintrag für Widgets, Kurzbefehle und Siri.
struct ItemEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Eintrag"
    static var defaultQuery = ItemEntityQuery()

    var id: UUID
    var title: String
    var subtitle: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(subtitle)")
    }

    init(id: UUID, title: String, subtitle: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
    }

    init(item: WidgetItem, now: Date = .now) {
        self.init(
            id: item.id,
            title: item.title,
            subtitle: Countdown.phrase(for: item.schedule, now: now, calendar: AppFormat.calendar, workdays: item.workdays)
        )
    }
}

struct ItemEntityQuery: EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [ItemEntity] {
        LanguageChoice.apply()
        let snapshot = SharedStore.currentSnapshot()
        return identifiers.compactMap { id in
            snapshot.items.first { $0.id == id }.map { ItemEntity(item: $0) }
        }
    }

    func entities(matching string: String) async throws -> [ItemEntity] {
        LanguageChoice.apply()
        return SharedStore.currentSnapshot().items
            .filter { $0.title.localizedCaseInsensitiveContains(string) }
            .map { ItemEntity(item: $0) }
    }

    func suggestedEntities() async throws -> [ItemEntity] {
        LanguageChoice.apply()
        let snapshot = SharedStore.currentSnapshot()
        let now = Date.now
        let active = snapshot.upcoming(now: now, calendar: AppFormat.calendar)
        let activeIDs = Set(active.map(\.id))
        // Aktive zuerst, danach z. B. vergangene Ereignisse („Rauchfrei seit …“).
        let others = snapshot.items.filter { !activeIDs.contains($0.id) }
        return (active + others).map { ItemEntity(item: $0, now: now) }
    }
}

// MARK: - Liste

struct CategoryEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Liste"
    static var defaultQuery = CategoryEntityQuery()

    var id: UUID
    var name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct CategoryEntityQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [CategoryEntity] {
        let categories = SharedStore.loadSnapshot().categories
        return identifiers.compactMap { id in
            categories.first { $0.id == id }.map { CategoryEntity(id: $0.id, name: $0.name) }
        }
    }

    func suggestedEntities() async throws -> [CategoryEntity] {
        SharedStore.loadSnapshot().categories.map { CategoryEntity(id: $0.id, name: $0.name) }
    }
}

// MARK: - Filter

enum KindFilterOption: String, AppEnum {
    case all
    case tasks
    case events

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Art"
    static var caseDisplayRepresentations: [KindFilterOption: DisplayRepresentation] = [
        .all: "Alle",
        .tasks: "Nur Aufgaben",
        .events: "Nur Ereignisse"
    ]

    var coreFilter: WidgetKindFilter {
        WidgetKindFilter(rawValue: rawValue) ?? .all
    }
}
