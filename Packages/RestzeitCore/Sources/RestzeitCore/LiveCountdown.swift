import Foundation

/// Ein Countdown auf dem Sperrbildschirm.
public struct LiveCountdownSlot: Equatable, Sendable {
    public var itemID: UUID
    public var start: Date
    public var due: Date

    public init(itemID: UUID, start: Date, due: Date) {
        self.itemID = itemID
        self.start = start
        self.due = due
    }

    /// Erkennt denselben Countdown wieder. Ein neuer Termin ist ein neuer Countdown.
    public var key: String { Self.key(itemID: itemID, due: due) }

    public static func key(itemID: UUID, due: Date) -> String { "\(itemID.uuidString)|\(Int(due.timeIntervalSince1970))" }

    /// Termin aus einem gespeicherten Schlüssel.
    public static func due(ofKey key: String) -> Date? {
        key.split(separator: "|").last.flatMap { TimeInterval($0) }.map(Date.init(timeIntervalSince1970:))
    }
}

/// Legt fest, welche Termine auf dem Sperrbildschirm herunterzählen. Es läuft immer nur einer: Der nächste beginnt
/// frühestens, wenn der vorige vorbei ist.
public enum LiveCountdownPlanner {
    /// So lange vor dem Termin beginnt der Countdown.
    public static let lead: TimeInterval = 2 * 3600
    /// Kann iOS den Beginn nicht planen, startet er beim Öffnen der App. Dafür reicht das Fenster weiter zurück.
    /// Länger als vier Stunden lässt iOS einen beendeten Countdown nicht stehen.
    public static let reach: TimeInterval = 4 * 3600
    /// Kürzer lohnt sich kein eigener Countdown.
    static let minimum: TimeInterval = 5 * 60

    /// - Parameters:
    ///   - entries: Termine mit Uhrzeit, die in Frage kommen
    ///   - canSchedule: iOS kann den Beginn planen (ab iOS 26).
    public static func slots(
        _ entries: [(itemID: UUID, due: Date)], now: Date, canSchedule: Bool, limit: Int = 4
    ) -> [LiveCountdownSlot] {
        var result: [LiveCountdownSlot] = []
        var free = now
        let window = canSchedule ? lead : reach
        for entry in entries.filter({ $0.due.timeIntervalSince(now) > 60 }).sorted(by: { ($0.due, $0.itemID.uuidString) < ($1.due, $1.itemID.uuidString) }) {
            let start = max(free, entry.due.addingTimeInterval(-window))
            guard canSchedule || start <= now else { break }
            // Der allererste darf auch kurz sein: Wer die App fünf Minuten vor dem Termin öffnet, sieht ihn noch.
            guard result.isEmpty || entry.due.timeIntervalSince(start) >= minimum else { continue }
            result.append(LiveCountdownSlot(itemID: entry.itemID, start: start, due: entry.due))
            free = entry.due
            if result.count >= limit { break }
        }
        return result
    }
}
