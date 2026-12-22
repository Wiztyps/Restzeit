import Foundation

/// Punkt einer Unterliste („Checkliste“) in einem Eintrag.
public struct ChecklistEntry: Codable, Hashable, Sendable {
    public var text: String
    public var isDone: Bool

    public init(text: String, isDone: Bool = false) {
        self.text = text
        self.isDone = isDone
    }
}

/// Speicherform der Unterliste: eine Zeile je Punkt, „[ ] offen“ bzw. „[x] erledigt“.
/// Als Text bleibt sie in iCloud, Sicherung und Export lesbar.
public enum Checklist {
    public static func decode(_ raw: String) -> [ChecklistEntry] {
        raw.split(separator: "\n").compactMap { line in
            let text = line.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            let lower = text.lowercased()
            if lower.hasPrefix("[x]") {
                return ChecklistEntry(text: text.dropFirst(3).trimmingCharacters(in: .whitespaces), isDone: true)
            }
            if lower.hasPrefix("[ ]") {
                return ChecklistEntry(text: text.dropFirst(3).trimmingCharacters(in: .whitespaces), isDone: false)
            }
            return ChecklistEntry(text: text)
        }
    }

    public static func encode(_ entries: [ChecklistEntry]) -> String {
        entries
            .map { ChecklistEntry(text: $0.text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces), isDone: $0.isDone) }
            .filter { !$0.text.isEmpty }
            .map { "[\($0.isDone ? "x" : " ")] \($0.text)" }
            .joined(separator: "\n")
    }

    /// Alle Punkte wieder offen – bei wiederkehrenden Aufgaben beginnt die Unterliste von vorn.
    public static func reset(_ raw: String) -> String {
        encode(decode(raw).map { ChecklistEntry(text: $0.text) })
    }
}

/// Bereich, zu dem ein Eintrag oder eine Liste gehört.
public enum Workspace: String, Codable, CaseIterable, Sendable, Identifiable {
    case personal
    case work

    public var id: String { rawValue }

    /// Zugehörigkeit einer Liste bzw. eines Eintrags. Leerer Wert (Bestand aus Version 1.0) = Privat.
    /// „both“ ist in beiden Bereichen sichtbar.
    public static let bothRaw = "both"

    public func contains(_ raw: String) -> Bool {
        if raw == Self.bothRaw { return true }
        return (Workspace(rawValue: raw) ?? .personal) == self
    }
}

/// Zusätzliche Angaben zu einem Eintrag. Alle Felder sind freiwillig.
public struct EntryDetails: Codable, Hashable, Sendable {
    public var location: String
    public var link: String
    /// Person, Telefonnummer oder E-Mail-Adresse.
    public var contact: String
    public var priority: ItemPriority
    /// Dauer in Minuten (0 = keine Angabe); ganze Tage als Vielfache von 1440.
    public var durationMinutes: Int
    /// Unterliste in der Speicherform von `Checklist`.
    public var checklist: String
    /// Bereich (Privat/Arbeit), nur maßgeblich ohne Liste.
    public var space: String
    /// Eigene Punktzahl für das Belohnungssystem (0 = Standard).
    public var points: Int

    public init(
        location: String = "", link: String = "", contact: String = "", priority: ItemPriority = .none,
        durationMinutes: Int = 0, checklist: String = "", space: String = "", points: Int = 0
    ) {
        self.location = location
        self.link = link
        self.contact = contact
        self.priority = priority
        self.durationMinutes = max(0, durationMinutes)
        self.checklist = checklist
        self.space = space
        self.points = max(0, points)
    }

    enum CodingKeys: String, CodingKey {
        case location, link, contact, priority, durationMinutes, checklist, space, points
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            location: try c.decodeIfPresent(String.self, forKey: .location) ?? "",
            link: try c.decodeIfPresent(String.self, forKey: .link) ?? "",
            contact: try c.decodeIfPresent(String.self, forKey: .contact) ?? "",
            priority: ItemPriority(rawValue: try c.decodeIfPresent(Int.self, forKey: .priority) ?? 0) ?? .none,
            durationMinutes: try c.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 0,
            checklist: try c.decodeIfPresent(String.self, forKey: .checklist) ?? "",
            space: try c.decodeIfPresent(String.self, forKey: .space) ?? "",
            points: try c.decodeIfPresent(Int.self, forKey: .points) ?? 0
        )
    }

    public var isEmpty: Bool { self == EntryDetails() }
}
