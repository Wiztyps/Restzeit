import Foundation

/// Darstellung von Restzeiten in Listen.
public enum CountdownStyle: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Immer in Tagen („in 412 Tagen“).
    case days
    /// Ab 30 Tagen in Jahren, Monaten und Tagen („in 1 Jahr, 1 Monat und 16 Tagen“).
    case detailed

    public var id: String { rawValue }
}

/// Texte für Restzeiten, Intervalle und Regeln auf Deutsch und Englisch.
///
/// Grammatik (Singular/Plural, Dativ) wird hier zentral behandelt und ist durch Tests abgesichert.
public enum AppText {

    // MARK: Einheiten

    public static func unit(_ unit: IntervalUnit, count: Int) -> String {
        let one = count == 1
        switch unit {
        case .day: return one ? L("Tag", "day") : L("Tage", "days")
        case .week: return one ? L("Woche", "week") : L("Wochen", "weeks")
        case .month: return one ? L("Monat", "month") : L("Monate", "months")
        case .year: return one ? L("Jahr", "year") : L("Jahre", "years")
        }
    }

    /// Dativ, z. B. „in 3 Tagen“, „vor 2 Monaten“.
    public static func unitDative(_ unit: IntervalUnit, count: Int) -> String {
        guard L10n.language == .de, count != 1 else { return Self.unit(unit, count: count) }
        switch unit {
        case .day: return "Tagen"
        case .week: return "Wochen"
        case .month: return "Monaten"
        case .year: return "Jahren"
        }
    }

    public static func days(_ count: Int) -> String {
        "\(count) \(unit(.day, count: count))"
    }

    /// „1 Eintrag“, „3 Einträge“
    public static func entries(_ count: Int) -> String {
        count == 1 ? L("1 Eintrag", "1 entry") : L("\(count) Einträge", "\(count) entries")
    }

    // MARK: Regeln & Arten

    public static func kindName(_ kind: ItemKind) -> String {
        switch kind {
        case .event: return L("Ereignis", "Event")
        case .task: return L("Aufgabe", "Task")
        }
    }

    public static func modeName(_ mode: RepeatMode) -> String {
        switch mode {
        case .once: return L("Einmalig", "Once")
        case .fixed: return L("Fester Rhythmus", "Fixed schedule")
        case .afterCompletion: return L("Ab Erledigung", "After completion")
        }
    }

    public static func modeExplanation(_ mode: RepeatMode, kind: ItemKind) -> String {
        switch (mode, kind) {
        case (.once, .event):
            return L("Ein einzelner Termin. Danach zeigt die App, wie lange er zurückliegt.",
                     "A single date. Afterwards the app shows how long ago it was.")
        case (.once, .task):
            return L("Eine einzelne Aufgabe. Wird sie nicht rechtzeitig erledigt, bleibt sie überfällig, bis du sie abhakst.",
                     "A single task. If it isn't done in time, it stays overdue until you check it off.")
        case (.fixed, .event):
            return L("Wiederholt sich automatisch nach Plan, z. B. jedes Jahr am selben Tag.",
                     "Repeats automatically on schedule, e.g. every year on the same day.")
        case (.fixed, .task):
            return L("Termine folgen einem festen Plan (z. B. immer am 1.). Erledigst du zu spät, bleibt der nächste Plantermin bestehen.",
                     "Dates follow a fixed plan (e.g. always on the 1st). If you finish late, the next planned date stays the same.")
        case (.afterCompletion, _):
            return L("Bleibt offen, bis du sie erledigst. Ab dem Tag der Erledigung beginnt das Intervall neu.",
                     "Stays open until you finish it. The interval restarts on the day of completion.")
        }
    }

    /// Kurzbeschreibung einer Regel, z. B. „Monatlich“, „Alle 2 Wochen“, „3 Monate nach Erledigung“.
    public static func ruleDescription(_ rule: RepeatRule) -> String {
        switch rule.mode {
        case .once:
            return L("Einmalig", "Once")
        case .fixed:
            if rule.interval == 1 {
                switch rule.unit {
                case .day: return L("Täglich", "Daily")
                case .week: return L("Wöchentlich", "Weekly")
                case .month: return L("Monatlich", "Monthly")
                case .year: return L("Jährlich", "Yearly")
                }
            }
            let unitText = unit(rule.unit, count: rule.interval)
            return L("Alle \(rule.interval) \(unitText)", "Every \(rule.interval) \(unitText)")
        case .afterCompletion:
            let unitText = unit(rule.unit, count: rule.interval)
            return L("\(rule.interval) \(unitText) nach Erledigung", "\(rule.interval) \(unitText) after completion")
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
            return parts.dropLast().joined(separator: ", ") + L(" und ", " and ") + parts[parts.count - 1]
        }
    }

    /// „9 Wochen und 2 Tage“.
    public static func weeksAndDays(totalDays: Int) -> String {
        let value = abs(totalDays)
        let weeks = value / 7
        let rest = value % 7
        if weeks == 0 { return days(rest) }
        let weekText = "\(weeks) \(unit(.week, count: weeks))"
        return rest == 0 ? weekText : joinList([weekText, days(rest)])
    }

    /// Stunden und Minuten, z. B. „3 Std. 20 Min.“.
    public static func hoursMinutes(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds) / 60)
        let hours = total / 60
        let minutes = total % 60
        let hourText = L("\(hours) Std.", "\(hours) hr")
        if hours == 0 { return L("\(max(1, minutes)) Min.", "\(max(1, minutes)) min") }
        if minutes == 0 { return hourText }
        return "\(hourText) " + L("\(minutes) Min.", "\(minutes) min")
    }

    /// Dauer eines Termins, z. B. „45 Min.“, „2 Std.“, „3 Tage“.
    public static func length(minutes: Int) -> String {
        if minutes >= 1440 && minutes % 1440 == 0 { return days(minutes / 1440) }
        return hoursMinutes(seconds: TimeInterval(minutes * 60))
    }

    // MARK: Arbeitstage

    /// „Noch 8 Arbeitstage“
    public static func workdaysLeft(_ count: Int) -> String {
        switch count {
        case ..<1: return L("Kein Arbeitstag mehr", "No workdays left")
        case 1: return L("Noch 1 Arbeitstag", "1 workday left")
        default: return L("Noch \(count) Arbeitstage", "\(count) workdays left")
        }
    }

    public static func workdayUnit(_ count: Int) -> String {
        count == 1 ? L("Arbeitstag", "workday") : L("Arbeitstage", "workdays")
    }

    // MARK: Priorität

    public static func priorityName(_ priority: ItemPriority) -> String {
        switch priority {
        case .none: return L("Keine", "None")
        case .low: return L("Niedrig", "Low")
        case .medium: return L("Mittel", "Medium")
        case .high: return L("Hoch", "High")
        }
    }

    public static var noDate: String { L("Ohne Termin", "No date") }

    /// Beispiel in der Einführung. Die App liest es dort wirklich aus, ein Test prüft beide Sprachen.
    public static var introSentence: String {
        L("Zahnarzt am Dienstag um 10 Uhr in der Kantstraße", "Dentist on Tuesday at 10 am on Main Street")
    }
}

/// Dringlichkeit eines Eintrags. Die Zahlen entsprechen der Reihenfolge, nicht den Werten aus EventKit.
public enum ItemPriority: Int, Codable, CaseIterable, Sendable, Identifiable {
    case none = 0
    case low = 1
    case medium = 2
    case high = 3

    public var id: Int { rawValue }

    /// Werte der Erinnerungen-App (iCalendar): 1–4 hoch, 5 mittel, 6–9 niedrig, 0 keine.
    public init(eventKitValue: Int) {
        switch eventKitValue {
        case 1...4: self = .high
        case 5: self = .medium
        case 6...9: self = .low
        default: self = .none
        }
    }

    public var eventKitValue: Int {
        switch self {
        case .none: return 0
        case .low: return 9
        case .medium: return 5
        case .high: return 1
        }
    }

    /// „!“, „!!“, „!!!“
    public var marks: String { String(repeating: "!", count: rawValue) }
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
    ///
    /// Mit `workdays` zählen bis zum Termin nur Arbeitstage: „Noch 8 Arbeitstage“. Überfälliges bleibt bei Kalendertagen.
    public static func phrase(
        for schedule: ItemSchedule,
        now: Date,
        calendar: Calendar,
        style: CountdownStyle = .days,
        workdays: HolidayRegion? = nil
    ) -> String {
        let state = schedule.state(now: now, calendar: calendar)
        if state == .completed {
            return schedule.kind == .task ? L("Erledigt", "Done") : L("Archiviert", "Archived")
        }
        if state == .unscheduled { return AppText.noDate }

        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = calendar.dayDistance(from: now, to: due)

        switch state {
        case .completed, .unscheduled:
            return ""

        case .overdue:
            if days == 0 {
                let text = AppText.hoursMinutes(seconds: now.timeIntervalSince(due))
                return L("Seit \(text) überfällig", "Overdue for \(text)")
            }
            if days == -1 { return L("Seit gestern überfällig", "Overdue since yesterday") }
            if style == .detailed && -days >= 30 {
                let c = AppText.components(between: due, and: now, calendar: calendar)
                let text = AppText.duration(years: c.years, months: c.months, days: c.days, dative: true)
                return L("Seit \(text) überfällig", "Overdue for \(text)")
            }
            return L("Seit \(-days) Tagen überfällig", "\(-days) days overdue")

        case .past:
            if days == 0 {
                let text = AppText.hoursMinutes(seconds: now.timeIntervalSince(due))
                return L("Heute, vor \(text)", "Today, \(text) ago")
            }
            if days == -1 { return L("Gestern", "Yesterday") }
            if style == .detailed && -days >= 30 {
                let c = AppText.components(between: due, and: now, calendar: calendar)
                let text = AppText.duration(years: c.years, months: c.months, days: c.days, dative: true)
                return L("Vor \(text)", "\(text) ago")
            }
            return L("Vor \(-days) Tagen", "\(-days) days ago")

        case .today:
            if schedule.isAllDay { return L("Heute", "Today") }
            let text = AppText.hoursMinutes(seconds: due.timeIntervalSince(now))
            return L("In \(text)", "In \(text)")

        case .upcoming:
            if days == 1 { return L("Morgen", "Tomorrow") }
            if let workdays {
                return AppText.workdaysLeft(Workdays.count(after: now, through: due, region: workdays, calendar: calendar))
            }
            if days == 2 { return L("Übermorgen", "In 2 days") }
            if style == .detailed && days >= 30 {
                let c = AppText.components(between: now, and: due, calendar: calendar)
                let text = AppText.duration(years: c.years, months: c.months, days: c.days, dative: true)
                return L("In \(text)", "In \(text)")
            }
            return L("In \(days) Tagen", "In \(days) days")
        }
    }

    /// Kompakter Badge: „12 / Tage“, „Heute“, „−3 / Tage“ (überfällig), „+5 / Tage“ (vergangen), „–“ (ohne Termin).
    public static func badge(
        for schedule: ItemSchedule, now: Date, calendar: Calendar, workdays: HolidayRegion? = nil
    ) -> CountdownBadgeText {
        let state = schedule.state(now: now, calendar: calendar)
        if state == .completed {
            return CountdownBadgeText(value: "✓", unit: schedule.kind == .task ? L("Erledigt", "Done") : L("Archiv", "Archive"))
        }
        if state == .unscheduled { return CountdownBadgeText(value: "–", unit: "") }

        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = calendar.dayDistance(from: now, to: due)
        let today = L("Heute", "Today")
        switch state {
        case .completed, .unscheduled:
            return CountdownBadgeText(value: "–", unit: "")
        case .today:
            return CountdownBadgeText(value: today, unit: "")
        case .upcoming:
            if let workdays, days > 1 {
                let count = Workdays.count(after: now, through: due, region: workdays, calendar: calendar)
                return CountdownBadgeText(value: "\(count)", unit: AppText.workdayUnit(count))
            }
            return CountdownBadgeText(value: "\(days)", unit: AppText.unit(.day, count: days))
        case .overdue:
            if days == 0 {
                return CountdownBadgeText(value: today, unit: L("überfällig", "overdue"))
            }
            return CountdownBadgeText(value: "−\(-days)", unit: AppText.unit(.day, count: -days))
        case .past:
            if days == 0 { return CountdownBadgeText(value: today, unit: L("vorbei", "passed")) }
            return CountdownBadgeText(value: "+\(-days)", unit: AppText.unit(.day, count: -days))
        }
    }

    /// Ausführliche Zerlegung für die Detailansicht, z. B. „1 Jahr, 2 Monate und 3 Tage“.
    public static func breakdown(for schedule: ItemSchedule, now: Date, calendar: Calendar) -> String? {
        guard schedule.hasDueDate else { return nil }
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let days = abs(calendar.dayDistance(from: now, to: due))
        guard days >= 7 else { return nil }
        var lines = [AppText.weeksAndDays(totalDays: days)]
        if days >= 30 {
            let c = AppText.components(between: now, and: due, calendar: calendar)
            lines.insert(AppText.duration(years: c.years, months: c.months, days: c.days, dative: false), at: 0)
        }
        return lines.joined(separator: " · ")
    }

    /// Verbleibender Anteil, bezogen auf ein Fenster von 30 Tagen (1 = noch 30 Tage oder mehr, 0 = fällig).
    /// Grundlage für Sandleiste, Maßkette, Zeitskala und Tagesraster.
    public static func remainingShare(for schedule: ItemSchedule, now: Date, calendar: Calendar, window: Int = 30) -> Double {
        switch schedule.state(now: now, calendar: calendar) {
        case .upcoming:
            let days = schedule.dayDelta(now: now, calendar: calendar)
            return min(1, max(0, Double(days) / Double(max(1, window))))
        case .today, .overdue, .past, .completed, .unscheduled:
            return 0
        }
    }
}
