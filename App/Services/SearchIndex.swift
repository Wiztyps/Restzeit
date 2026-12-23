import CoreSpotlight
import Foundation
import RestzeitCore
import UniformTypeIdentifiers

/// Offene Einträge in der iPhone-Suche. Ein Tipp auf einen Treffer öffnet den Eintrag (siehe `RestzeitApp`).
///
/// Der Suchindex liegt auf dem iPhone. Gemeldet wird nur, was sich seit dem letzten Mal geändert hat.
@MainActor
enum SearchIndex {
    private static let domain = "entries"
    private static var task: Task<Void, Never>?
    private static var loaded: State?

    /// Stand der letzten Meldung. Er liegt im Cache-Ordner, der in keiner Sicherung landet: Auf einem neuen iPhone ist der
    /// Suchindex leer, dann muss alles neu gemeldet werden.
    private struct State: Codable {
        /// iOS-Version und Sprache. Ändert sich eine davon, beginnt der Index von vorn.
        var context = ""
        /// Fingerabdruck je Eintrag.
        var entries: [String: String] = [:]
    }

    /// Alles, was von einem Eintrag in der Suche steht.
    struct Entry {
        let id: String
        let title: String
        let kind: ItemKind
        let due: Date?
        let isAllDay: Bool
        let place: String
        let list: String
        let contact: String
        let notes: String

        var fingerprint: String {
            let date = due.map { "\($0.timeIntervalSince1970)\(isAllDay)" } ?? ""
            return Fingerprint.of([title, kind.rawValue, date, place, list, contact, notes].joined(separator: "\u{1F}"))
        }
    }

    private static var stateURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("search-index.json")
    }

    static func entries(_ items: [CountdownItem]) -> [Entry] {
        let now = Date.now
        return items.filter { !$0.isCompleted }.map { item in
            Entry(
                id: item.id.uuidString, title: item.title, kind: item.kind, due: item.hasDueDate ? item.effectiveDueDate(now: now) : nil,
                isAllDay: item.isAllDay, place: item.location, list: item.category?.name ?? "", contact: item.contact,
                notes: String(item.notes.prefix(300))
            )
        }
    }

    static func update(_ entries: [Entry]) async {
        let previous = task
        let current = Task {
            await previous?.value
            await run(entries)
        }
        task = current
        await current.value
    }

    private static func run(_ entries: [Entry]) async {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let context = "\(ProcessInfo.processInfo.operatingSystemVersionString)|\(L10n.language.rawValue)"
        var state = loaded ?? (try? Data(contentsOf: stateURL)).flatMap { try? JSONDecoder().decode(State.self, from: $0) } ?? State()
        let startsOver = state.context != context
        if startsOver { state = State(context: context) }

        let current = Dictionary(entries.map { ($0.id, $0.fingerprint) }, uniquingKeysWith: { first, _ in first })
        let changed = entries.filter { state.entries[$0.id] != current[$0.id] }
        let removed = state.entries.keys.filter { current[$0] == nil }
        guard startsOver || !changed.isEmpty || !removed.isEmpty else {
            loaded = state
            return
        }
        let index = CSSearchableIndex.default()
        do {
            if startsOver { try await index.deleteSearchableItems(withDomainIdentifiers: [domain]) }
            if !removed.isEmpty { try await index.deleteSearchableItems(withIdentifiers: Array(removed)) }
            if !changed.isEmpty { try await index.indexSearchableItems(changed.map { searchable($0) }) }
        } catch {
            // Beim nächsten Lauf noch einmal
            print("iPhone-Suche nicht aktualisiert: \(error.localizedDescription)")
            return
        }
        state.entries = current
        loaded = state
        try? JSONEncoder().encode(state).write(to: stateURL, options: .atomic)
    }

    private static func searchable(_ entry: Entry) -> CSSearchableItem {
        let attributes = CSSearchableItemAttributeSet(contentType: .content)
        attributes.title = entry.title
        // Ein festes Datum statt „in 12 Tagen“: Der Text bleibt stehen, bis sich der Eintrag ändert.
        let due = entry.due.map { AppFormat.dates.dueText($0, isAllDay: entry.isAllDay) } ?? AppText.noDate
        let details = [due, entry.place, entry.list].filter { !$0.isEmpty }.joined(separator: " · ")
        attributes.contentDescription = entry.notes.isEmpty ? details : "\(details)\n\(entry.notes)"
        attributes.keywords = [AppText.kindName(entry.kind), entry.list, entry.contact, AppInfo.name].filter { !$0.isEmpty }
        let result = CSSearchableItem(uniqueIdentifier: entry.id, domainIdentifier: domain, attributeSet: attributes)
        // Sonst verschwände der Eintrag nach einem Monat.
        result.expirationDate = .distantFuture
        return result
    }
}
