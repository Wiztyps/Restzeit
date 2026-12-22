import Foundation

// Belohnungssystem („Hannahconda Beta“): Punkte für erledigte Aufgaben, die sich gegen
// selbst festgelegte Belohnungen einlösen lassen.

/// Vom Nutzer festgelegte Regeln.
public struct RewardRules: Codable, Equatable, Sendable {
    /// Punkte je erledigter Aufgabe, wenn der Eintrag keine eigene Punktzahl hat.
    public var basePoints: Int
    /// Zusätzliche Punkte, wenn die Aufgabe spätestens am Tag der Fälligkeit erledigt wurde.
    public var onTimeBonus: Int
    /// So viele Tage in Folge mit mindestens einer Erledigung ergeben den Serienbonus.
    public var streakLength: Int
    public var streakBonus: Int

    public init(basePoints: Int = 10, onTimeBonus: Int = 5, streakLength: Int = 7, streakBonus: Int = 30) {
        self.basePoints = max(0, basePoints)
        self.onTimeBonus = max(0, onTimeBonus)
        self.streakLength = max(2, streakLength)
        self.streakBonus = max(0, streakBonus)
    }

    public static func decode(_ text: String) -> RewardRules {
        guard let data = text.data(using: .utf8),
              let rules = try? JSONDecoder().decode(RewardRules.self, from: data) else { return RewardRules() }
        return RewardRules(basePoints: rules.basePoints, onTimeBonus: rules.onTimeBonus,
                           streakLength: rules.streakLength, streakBonus: rules.streakBonus)
    }

    public var encoded: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}

/// Eine selbst angelegte Belohnung.
public struct RewardRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID
    public var name: String
    public var cost: Int
    public var symbolName: String
    public var createdAt: Date

    public init(id: UUID = UUID(), name: String, cost: Int, symbolName: String, createdAt: Date) {
        self.id = id
        self.name = name
        self.cost = max(1, cost)
        self.symbolName = symbolName
        self.createdAt = createdAt
    }
}

/// Buchung auf dem Punktekonto (positiv: verdient, negativ: eingelöst).
public struct PointRecord: Codable, Equatable, Sendable, Identifiable {
    public enum Kind: String, Codable, Sendable {
        case task, streak, redemption
    }

    public var id: UUID
    public var date: Date
    public var amount: Int
    public var title: String
    public var kind: Kind
    /// Erledigung bzw. Belohnung, zu der die Buchung gehört.
    public var referenceID: UUID?

    public init(id: UUID = UUID(), date: Date, amount: Int, title: String, kind: Kind, referenceID: UUID? = nil) {
        self.id = id
        self.date = date
        self.amount = amount
        self.title = title
        self.kind = kind
        self.referenceID = referenceID
    }
}

public enum RewardEngine {
    /// Punkte für eine Erledigung. Aufgaben ohne Termin können nicht zu spät sein und zählen als pünktlich.
    public static func points(rules: RewardRules, itemPoints: Int, daysLate: Int) -> Int {
        let base = itemPoints > 0 ? itemPoints : rules.basePoints
        return base + (daysLate <= 0 ? rules.onTimeBonus : 0)
    }

    /// Tage in Folge mit mindestens einer Erledigung, die heute oder gestern enden.
    public static func streak(completions: [Date], now: Date, calendar: Calendar) -> Int {
        let days = Set(completions.map { calendar.startOfDay(for: $0) })
        guard !days.isEmpty else { return 0 }
        var cursor = calendar.startOfDay(for: now)
        if !days.contains(cursor) {
            // Heute noch nichts erledigt: Die Serie von gestern lebt noch.
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        var length = 0
        while days.contains(cursor) {
            length += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return length
    }

    /// Fällt mit dieser Erledigung der Serienbonus an? Nur bei der ersten Erledigung des Tages und
    /// immer dann, wenn die Serie ein Vielfaches der eingestellten Länge erreicht.
    public static func earnsStreakBonus(
        rules: RewardRules, earlierCompletions: [Date], completedAt: Date, calendar: Calendar
    ) -> Bool {
        guard rules.streakBonus > 0 else { return false }
        let alreadyToday = earlierCompletions.contains { calendar.isDate($0, inSameDayAs: completedAt) }
        guard !alreadyToday else { return false }
        let length = streak(completions: earlierCompletions + [completedAt], now: completedAt, calendar: calendar)
        return length > 0 && length % rules.streakLength == 0
    }

    public static func balance(_ records: [PointRecord]) -> Int {
        records.reduce(0) { $0 + $1.amount }
    }

    /// Nächstes Ziel: die günstigste Belohnung, die noch nicht erreicht ist – sonst die teuerste erreichbare.
    public static func nextGoal(costs: [Int], balance: Int) -> Int? {
        if let next = costs.filter({ $0 > balance }).min() { return next }
        return costs.max()
    }
}
