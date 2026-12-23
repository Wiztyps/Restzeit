import Foundation

/// Wie lange „Zuletzt gelöscht“ einen Eintrag aufhebt.
public enum TrashPolicy {
    public static let days = 30

    /// Verbleibende Tage. Am letzten Tag 0, danach negativ.
    public static func daysLeft(deletedAt: Date, now: Date, calendar: Calendar) -> Int {
        days - max(0, calendar.dayDistance(from: deletedAt, to: now))
    }

    public static func isExpired(deletedAt: Date, now: Date, calendar: Calendar) -> Bool {
        daysLeft(deletedAt: deletedAt, now: now, calendar: calendar) < 0
    }

    /// „Noch 27 Tage“, „Noch heute“
    public static func text(deletedAt: Date, now: Date, calendar: Calendar) -> String {
        let left = daysLeft(deletedAt: deletedAt, now: now, calendar: calendar)
        switch left {
        case ..<1: return L("Nur noch heute", "Today only")
        case 1: return L("Noch 1 Tag", "1 day left")
        default: return L("Noch \(left) Tage", "\(left) days left")
        }
    }
}

public extension ItemRecord {
    /// Vollständiger Eintrag samt Verlauf, im selben Format wie in einer Sicherung.
    func encoded() throws -> Data { try BackupCoding.makeEncoder().encode(self) }

    static func decode(_ data: Data) throws -> ItemRecord { try BackupCoding.makeDecoder().decode(ItemRecord.self, from: data) }
}
