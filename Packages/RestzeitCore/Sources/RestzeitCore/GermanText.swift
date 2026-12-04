import Foundation

/// Darstellung von Restzeiten in Listen.
public enum CountdownStyle: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Immer in Tagen („in 412 Tagen“).
    case days
    /// Ab 30 Tagen in Jahren, Monaten und Tagen („in 1 Jahr, 1 Monat und 16 Tagen“).
    case detailed

    public var id: String { rawValue }
}

/// Deutsche Texte für Restzeiten, Intervalle und Regeln.
///
/// Die App ist auf Deutsch ausgelegt. Grammatik (Singular/Plural, Dativ) wird hier
/// zentral behandelt und ist durch Tests abgesichert.
public enum GermanText {

    // MARK: Einheiten

    public static func unit(_ unit: IntervalUnit, count: Int) -> String {
        let one = count == 1
        switch unit {
        case .day: return one ? "Tag" : "Tage"
        case .week: return one ? "Woche" : "Wochen"
        case .month: return one ? "Monat" : "Monate"
        case .year: return one ? "Jahr" : "Jahre"
        }
    }

    /// Dativ, z. B. „in 3 Tagen“, „vor 2 Monaten“.
    public static func unitDative(_ unit: IntervalUnit, count: Int) -> String {
        let one = count == 1
        switch unit {
        case .day: return one ? "Tag" : "Tagen"
        case .week: return one ? "Woche" : "Wochen"
        case .month: return one ? "Monat" : "Monaten"
        case .year: return one ? "Jahr" : "Jahren"
        }
    }

    public static func days(_ count: Int) -> String {
        "\(count) \(unit(.day, count: count))"
    }

    public static func unitPickerLabel(_ unit: IntervalUnit, count: Int) -> String {
        Self.unit(unit, count: count)
    }

    // MARK: Regeln & Arten

    public static func kindName(_ kind: ItemKind) -> String {
        switch kind {
        case .event: return "Ereignis"
        case .task: return "Aufgabe"
        }
    }

    public static func modeName(_ mode: RepeatMode) -> String {
        switch mode {
        case .once: return "Einmalig"
        case .fixed: return "Fester Rhythmus"
        case .afterCompletion: return "Ab Erledigung"
        }
    }

    public static func modeExplanation(_ mode: RepeatMode, kind: ItemKind) -> String {
        switch (mode, kind) {
        case (.once, .event):
            return "Ein einzelner Termin. Danach zeigt Restzeit, wie lange er zurückliegt."
        case (.once, .task):
            return "Eine einzelne Aufgabe. Wird sie nicht rechtzeitig erledigt, bleibt sie überfällig, bis du sie abhakst."
        case (.fixed, .event):
            return "Wiederholt sich automatisch nach Plan, z. B. jedes Jahr am selben Tag."
        case (.fixed, .task):
            return "Termine folgen einem festen Plan (z. B. immer am 1.). Erledigst du zu spät, bleibt der nächste Plantermin bestehen."
        case (.afterCompletion, _):
            return "Bleibt offen, bis du sie erledigst. Ab dem Tag der Erledigung beginnt das Intervall neu."
        }
    }

    /// Kurzbeschreibung einer Regel, z. B. „Monatlich“, „Alle 2 Wochen“, „3 Monate nach Erledigung“.
    public static func ruleDescription(_ rule: RepeatRule) -> String {
        switch rule.mode {
        case .once:
            return "Einmalig"
        case .fixed:
            if rule.interval == 1 {
                switch rule.unit {
                case .day: return "Täglich"
                case .week: return "Wöchentlich"
                case .month: return "Monatlich"
                case .year: return "Jährlich"
                }
            }
            return "Alle \(rule.interval) \(unit(rule.unit, count: rule.interval))"
        case .afterCompletion:
            return "\(rule.interval) \(unit(rule.unit, count: rule.interval)) nach Erledigung"
        }
    }

    // MARK: Dauer

    /// Jahre, Monate und Tage zwischen zwei Kalendertagen (immer positiv).
    public static func components(between a: Date, and b: Date, calendar: Calendar) -> (years: Int, months: Int, days: Int) {
        let first = calendar.startOfDay(for: min(a, b))
        let second = calendar.startOfDay(for: max(a, b))
        let comps = calendar.dateComponents([.year, .month, .day], from: first, to: second)
        return (comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    /// „1 Jahr, 2 Monate und 3 Tage“ bzw. im Dativ „1 Jahr, 2 Monaten und 3 Tagen“.
    public static func duration(years: Int, months: Int, days: Int, dative: Bool) -> String {
        var parts: [String] = []
        let form: (IntervalUnit, Int) -> String = { u, c in dative ? unitDative(u, count: c) : unit(u, count: c) }
        if years > 0 { parts.append("\(years) \(form(.year, years))") }
        if months > 0 { parts.append("\(months) \(form(.month, months))") }
        if days > 0 || parts.isEmpty { parts.append("\(days) \(form(.day, days))") }
        return joinList(parts)
    }

    /// „A“, „A und B“, „A, B und C“.
    public static func joinList(_ parts: [String]) -> String {
        switch parts.count {
        case 0: return ""
        case 1: return parts[0]
        default:
            return parts.dropLast().joined(separator: ", ") + " und " + parts[parts.count - 1]
        }
    }

    /// „9 Wochen und 2 Tage“.
    public static func weeksAndDays(totalDays: Int) -> String {
        let value = abs(totalDays)
        let weeks = value / 7
        let rest = value % 7
        if weeks == 0 { return days(rest) }
        let weekText = "\(weeks) \(unit(.week, count: weeks))"
        return rest == 0 ? weekText : "\(weekText) und \(days(rest))"
    }

    /// Stunden und Minuten, z. B. „3 Std. 20 Min.“.
    public static func hoursMinutes(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds) / 60)
        let hours = total / 60
        let minutes = total % 60
        if hours == 0 { return "\(max(1, minutes)) Min." }
        if minutes == 0 { return "\(hours) Std." }
        return "\(hours) Std. \(minutes) Min."
    }
}

// MARK: - Countdown-Texte

/// Kurzform für Badges: großer Wert plus Einheit.
public struct CountdownBadgeText: Equatable, Sendable {
    public var value: String
    public var unit: String

    public init(value: String, unit: String) {
        self.value = value
        self.unit = unit
    }
}

public enum Countdown {

    /// Satz wie „In 12 Tagen“, „Morgen“, „Seit 3 Tagen überfällig“, „Vor 2 Tagen“.
    public static func phrase(
        for schedule: ItemSchedule,
        now: Date,
        calendar: Calendar,
        style: CountdownStyle = .days
    ) -> String {
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = calendar.dayDistance(from: now, to: due)

        switch schedule.state(now: now, calendar: calendar) {
        case .completed:
            return schedule.kind == .task ? "Erledigt" : "Archiviert"

        case .overdue:
            if days == 0 {
                return "Seit \(GermanText.hoursMinutes(seconds: now.timeIntervalSince(due))) überfällig"
            }
            if days == -1 { return "Seit gestern überfällig" }
            if style == .detailed && -days >= 30 {
                let c = GermanText.components(between: due, and: now, calendar: calendar)
                return "Seit \(GermanText.duration(years: c.years, months: c.months, days: c.days, dative: true)) überfällig"
            }
            return "Seit \(-days) Tagen überfällig"

        case .past:
            if days == 0 { return "Heute, vor \(GermanText.hoursMinutes(seconds: now.timeIntervalSince(due)))" }
            if days == -1 { return "Gestern" }
            if style == .detailed && -days >= 30 {
                let c = GermanText.components(between: due, and: now, calendar: calendar)
                return "Vor \(GermanText.duration(years: c.years, months: c.months, days: c.days, dative: true))"
            }
            return "Vor \(-days) Tagen"

        case .today:
            if schedule.isAllDay { return "Heute" }
            return "In \(GermanText.hoursMinutes(seconds: due.timeIntervalSince(now)))"

        case .upcoming:
            if days == 1 { return "Morgen" }
            if days == 2 { return "Übermorgen" }
            if style == .detailed && days >= 30 {
                let c = GermanText.components(between: now, and: due, calendar: calendar)
                return "In \(GermanText.duration(years: c.years, months: c.months, days: c.days, dative: true))"
            }
            return "In \(days) Tagen"
        }
    }

    /// Kompakter Badge: „12 / Tage“, „Heute“, „−3 / Tage“ (überfällig), „+5 / Tage“ (vergangen).
    public static func badge(for schedule: ItemSchedule, now: Date, calendar: Calendar) -> CountdownBadgeText {
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = calendar.dayDistance(from: now, to: due)
        switch schedule.state(now: now, calendar: calendar) {
        case .completed:
            return CountdownBadgeText(value: "✓", unit: schedule.kind == .task ? "Erledigt" : "Archiv")
        case .today:
            return CountdownBadgeText(value: "Heute", unit: "")
        case .upcoming:
            return CountdownBadgeText(value: "\(days)", unit: GermanText.unit(.day, count: days))
        case .overdue:
            if days == 0 {
                return CountdownBadgeText(value: "Heute", unit: "überfällig")
            }
            return CountdownBadgeText(value: "−\(-days)", unit: GermanText.unit(.day, count: -days))
        case .past:
            if days == 0 { return CountdownBadgeText(value: "Heute", unit: "vorbei") }
            return CountdownBadgeText(value: "+\(-days)", unit: GermanText.unit(.day, count: -days))
        }
    }

    /// Ausführliche Zerlegung für die Detailansicht, z. B. „1 Jahr, 2 Monate und 3 Tage“.
    public static func breakdown(for schedule: ItemSchedule, now: Date, calendar: Calendar) -> String? {
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = abs(calendar.dayDistance(from: now, to: due))
        guard days >= 7 else { return nil }
        var lines = [GermanText.weeksAndDays(totalDays: days)]
        if days >= 30 {
            let c = GermanText.components(between: now, and: due, calendar: calendar)
            lines.insert(GermanText.duration(years: c.years, months: c.months, days: c.days, dative: false), at: 0)
        }
        return lines.joined(separator: " · ")
    }
}
