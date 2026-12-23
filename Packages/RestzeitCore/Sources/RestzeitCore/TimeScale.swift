import Foundation

/// Skala für die ablaufende Zeit: ein Strich je Stunde, Tag, Arbeitstag, Woche oder Monat, rechts liegt der Termin.
///
/// Jeder Strich steht für eine echte Einheit. Reicht der Platz nicht für den ganzen Zeitraum, fällt der
/// Anfang weg, nicht das, was noch bleibt.
public struct TimeScale: Equatable, Sendable {
    public enum Unit: Sendable, CaseIterable {
        case hour, day, workday, week, month

        var seconds: TimeInterval {
            switch self {
            case .hour: return 3600
            case .day, .workday: return 86_400
            case .week: return 7 * 86_400
            case .month: return 30.4375 * 86_400
            }
        }

        /// So viele Striche zeigt die Skala mindestens.
        var minimum: Int {
            switch self {
            case .hour: return 24
            case .day: return 14
            case .workday: return 10
            case .week: return 13
            case .month: return 12
            }
        }

        /// Jeder wievielte Strich länger ist: 6 Stunden, eine Woche (oder Arbeitswoche), ein Vierteljahr, ein Jahr.
        var major: Int {
            switch self {
            case .hour: return 6
            case .day: return 7
            case .workday: return 5
            case .week: return 13
            case .month: return 12
            }
        }
    }

    public var unit: Unit
    /// Striche insgesamt.
    public var count: Int
    /// Davon noch vor uns. Der erste ist der angebrochene.
    public var remaining: Int

    public init(unit: Unit, count: Int, remaining: Int) {
        self.unit = unit
        self.count = count
        self.remaining = min(max(0, remaining), count)
    }

    /// - Parameters:
    ///   - remaining: Zeit bis zum Termin, ab null abwärts ist sie um
    ///   - elapsed: Zeit seit dem Anlegen
    ///   - limit: So viele Striche haben nebeneinander Platz.
    ///   - usesHours: Am letzten Tag Stunden zeigen. Aus, wenn daneben nur ganze Tage stehen.
    public init(remaining: TimeInterval, elapsed: TimeInterval, limit: Int, usesHours: Bool = true) {
        let left = max(0, remaining)
        let limit = max(limit, 1)
        // Rundungsfehler sollen keinen zusätzlichen Strich ergeben.
        func units(_ time: TimeInterval, _ unit: Unit) -> Int { Int((time / unit.seconds - 0.0001).rounded(.up)) }
        let unit: Unit
        if usesHours && left > 0 && left <= Unit.day.seconds && limit >= Unit.hour.minimum {
            unit = .hour
        } else {
            unit = [Unit.day, .week].first { units(left, $0) * 4 <= limit * 3 } ?? .month
        }
        let ahead = min(limit, units(left, unit))
        let behind = max(0, units(max(0, elapsed), unit))
        let total = unit == .hour ? unit.minimum : max(unit.minimum, ahead + behind)
        self.init(unit: unit, count: min(limit, total), remaining: ahead)
    }

    /// Ein Strich je Arbeitstag. `nil`, wenn der Termin dafür zu weit weg ist; dann gilt die Skala nach Kalender.
    public init?(workdays ahead: Int, elapsed behind: Int, limit: Int) {
        guard ahead > 0, ahead * 4 <= limit * 3 else { return nil }
        self.init(unit: .workday, count: min(limit, max(Unit.workday.minimum, ahead + max(0, behind))), remaining: ahead)
    }

    /// Längerer Strich, vom Termin aus gezählt (0 = der Termin selbst).
    public func isMajor(_ index: Int) -> Bool { index % unit.major == 0 }
}

/// Kalenderblatt der verbleibenden Zeit. Die letzte Zeile enthält den Termin.
///
/// Ein Feld ist ein Tag und eine Zeile eine Woche. Liegt der Termin weiter weg, sind es Wochen (eine Zeile je
/// Vierteljahr) oder Monate (eine Zeile je Jahr).
public struct TimeGrid: Equatable, Sendable {
    public enum Unit: Sendable { case day, week, month }

    public enum State: Sendable {
        /// Liegt vor dem Anlegen oder hinter dem Termin.
        case outside
        case past
        /// Heute, diese Woche, dieser Monat
        case now
        case ahead
        case due
    }

    public struct Cell: Equatable, Sendable {
        /// Tageszahl, `nil` bei Wochen und Monaten.
        public var day: Int?
        public var state: State
    }

    public var unit: Unit
    public var rows: [[Cell]]

    public init(due: Date, created: Date, now: Date, calendar: Calendar, rows: Int = 6) {
        let rows = max(1, rows)
        let dueDay = calendar.startOfDay(for: due), today = calendar.startOfDay(for: now), start = calendar.startOfDay(for: created)
        let offset = (calendar.component(.weekday, from: dueDay) - calendar.firstWeekday + 7) % 7
        let daysLeft = calendar.dayDistance(from: today, to: dueDay)
        let daysShown = (rows - 1) * 7 + offset

        if daysLeft <= daysShown {
            unit = .day
            let first = calendar.date(byAdding: .day, value: -daysShown, to: dueDay) ?? dueDay
            self.rows = (0..<rows).map { row in
                (0..<7).map { column in
                    let date = calendar.date(byAdding: .day, value: row * 7 + column, to: first) ?? first
                    let state: State = date == dueDay ? .due : date > dueDay || date < min(start, today) ? .outside : date == today ? .now : date > today ? .ahead : .past
                    return Cell(day: calendar.component(.day, from: date), state: state)
                }
            }
            return
        }

        let columns: Int, left: Int, elapsed: Int
        if daysLeft / 7 < rows * 13 {
            unit = .week
            columns = 13
            left = daysLeft / 7
            elapsed = max(0, calendar.dayDistance(from: start, to: today)) / 7
        } else {
            unit = .month
            columns = 12
            left = calendar.dateComponents([.month], from: today, to: dueDay).month ?? 0
            elapsed = max(0, calendar.dateComponents([.month], from: start, to: today).month ?? 0)
        }
        let total = rows * columns
        self.rows = (0..<rows).map { row in
            (0..<columns).map { column in
                let index = total - 1 - (row * columns + column) // vom Termin aus gezählt
                let state: State = index == 0 ? .due : index < left ? .ahead : index == left ? .now : index <= left + elapsed ? .past : .outside
                return Cell(day: nil, state: state)
            }
        }
    }
}
