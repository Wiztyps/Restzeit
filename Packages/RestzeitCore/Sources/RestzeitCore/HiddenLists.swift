import Foundation

/// Ausgeblendete Listen. Verbundene Kalender und Erinnerungslisten sind in der App auch Listen, deshalb gilt die
/// Auswahl für alles gleich. Einträge ohne Liste haben eine eigene Kennung.
///
/// Kalender, die nur angezeigt werden (Feiertage, Geburtstage), haben keine Liste. Für sie zählt ihre Kennung in iOS;
/// die App speichert sie getrennt, weil sie nur den Kalender betreffen.
public struct HiddenLists: Equatable, Sendable {
    static let unlisted = "ohne"
    private var ids: Set<String>

    public init(raw: String = "") {
        ids = Set(raw.split(separator: "\n").map(String.init))
    }

    /// Zum Speichern in den Einstellungen.
    public var raw: String { ids.sorted().joined(separator: "\n") }

    public var isEmpty: Bool { ids.isEmpty }

    /// `nil` steht für „Ohne Liste“.
    public func contains(_ listID: UUID?) -> Bool { ids.contains(Self.key(listID)) }

    public mutating func set(_ listID: UUID?, hidden: Bool) {
        if hidden { ids.insert(Self.key(listID)) } else { ids.remove(Self.key(listID)) }
    }

    public func contains(calendar id: String) -> Bool { ids.contains(id) }

    public mutating func set(calendar id: String, hidden: Bool) {
        if hidden { ids.insert(id) } else { ids.remove(id) }
    }

    private static func key(_ listID: UUID?) -> String { listID?.uuidString ?? unlisted }
}
