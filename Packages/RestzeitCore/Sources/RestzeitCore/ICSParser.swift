import Foundation

/// Ein Termin aus einer iCalendar-Datei (.ics), z. B. aus Google Kalender, Outlook oder iCloud.
public struct ICSEvent: Equatable, Sendable {
    public var uid: String?
    public var summary: String
    public var notes: String?
    public var location: String?
    /// Erstes Vorkommen (DTSTART bzw. DUE bei Aufgaben).
    public var start: Date
    public var isAllDay: Bool
    /// Wiederholung (vereinfacht auf Intervall + Einheit), sonst `nil`.
    public var rule: RepeatRule?
    /// Die Regel enthält Details (z. B. mehrere Wochentage), die vereinfacht wurden.
    public var hasComplexRecurrence: Bool
    /// Stammt aus einer VTODO-Komponente (Aufgabe).
    public var isTodo: Bool
    /// Dauer in Minuten (DTEND bzw. DURATION), 0 = keine Angabe. Ganztägig als Vielfaches von 1440.
    public var durationMinutes: Int

    public init(
        uid: String?, summary: String, notes: String?, location: String?, start: Date,
        isAllDay: Bool, rule: RepeatRule?, hasComplexRecurrence: Bool, isTodo: Bool, durationMinutes: Int = 0
    ) {
        self.uid = uid
        self.summary = summary
        self.notes = notes
        self.location = location
        self.start = start
        self.isAllDay = isAllDay
        self.rule = rule
        self.hasComplexRecurrence = hasComplexRecurrence
        self.isTodo = isTodo
        self.durationMinutes = durationMinutes
    }
}

/// Schlanker Parser für iCalendar (RFC 5545). Unterstützt VEVENT und VTODO mit
/// DTSTART/DUE (Datum, UTC, TZID, „floating“), SUMMARY, DESCRIPTION, LOCATION,
/// UID, STATUS und vereinfachten RRULEs. Zeilenfaltung und Escapes werden aufgelöst.
public enum ICSParser {

    struct ContentLine: Equatable {
        var name: String
        var params: [String: String]
        var value: String
    }

    public static func parse(_ text: String, calendar: Calendar = .current, now: Date = Date()) -> [ICSEvent] {
        var events: [ICSEvent] = []
        var current: [ContentLine]?
        var componentType = ""
        var nestedDepth = 0

        for line in unfold(text) {
            guard let content = parseLine(line) else { continue }
            switch content.name {
            case "BEGIN":
                let component = content.value.trimmingCharacters(in: .whitespaces).uppercased()
                if current == nil {
                    if component == "VEVENT" || component == "VTODO" {
                        current = []
                        componentType = component
                        nestedDepth = 0
                    }
                } else {
                    nestedDepth += 1 // z. B. VALARM innerhalb eines VEVENT
                }
            case "END":
                guard let lines = current else { continue }
                if nestedDepth > 0 {
                    nestedDepth -= 1
                } else {
                    if let event = makeEvent(from: lines, type: componentType, calendar: calendar, now: now) {
                        events.append(event)
                    }
                    current = nil
                }
            default:
                if current != nil && nestedDepth == 0 {
                    current?.append(content)
                }
            }
        }
        return events
    }

    // MARK: Zeilen

    /// Normalisiert Zeilenenden und löst gefaltete Zeilen auf.
    static func unfold(_ text: String) -> [String] {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        var lines: [String] = []
        for raw in normalized.split(separator: "\n", omittingEmptySubsequences: false) {
            if let first = raw.first, first == " " || first == "\t", !lines.isEmpty {
                lines[lines.count - 1] += raw.dropFirst()
            } else {
                lines.append(String(raw))
            }
        }
        return lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    /// Zerlegt `NAME;PARAM=WERT:INHALT`.
    static func parseLine(_ line: String) -> ContentLine? {
        var inQuotes = false
        var colonIndex: String.Index?
        for index in line.indices {
            let character = line[index]
            if character == "\"" {
                inQuotes.toggle()
            } else if character == ":" && !inQuotes {
                colonIndex = index
                break
            }
        }
        guard let colon = colonIndex else { return nil }
        let head = line[..<colon]
        let value = String(line[line.index(after: colon)...])

        var parts: [String] = []
        var currentPart = ""
        inQuotes = false
        for character in head {
            if character == "\"" {
                inQuotes.toggle()
                currentPart.append(character)
            } else if character == ";" && !inQuotes {
                parts.append(currentPart)
                currentPart = ""
            } else {
                currentPart.append(character)
            }
        }
        parts.append(currentPart)

        let name = (parts.first ?? "").trimmingCharacters(in: .whitespaces).uppercased()
        guard !name.isEmpty else { return nil }
        var params: [String: String] = [:]
        for part in parts.dropFirst() {
            guard let equals = part.firstIndex(of: "=") else { continue }
            let key = part[..<equals].trimmingCharacters(in: .whitespaces).uppercased()
            var paramValue = String(part[part.index(after: equals)...])
            if paramValue.count >= 2, paramValue.hasPrefix("\""), paramValue.hasSuffix("\"") {
                paramValue = String(paramValue.dropFirst().dropLast())
            }
            params[key] = paramValue
        }
        return ContentLine(name: name, params: params, value: value)
    }

    /// Löst iCalendar-Escapes auf (\n, \, \; \\).
    static func unescape(_ text: String) -> String {
        var result = ""
        var escaping = false
        for character in text {
            if escaping {
                switch character {
                case "n", "N": result.append("\n")
                default: result.append(character)
                }
                escaping = false
            } else if character == "\\" {
                escaping = true
            } else {
                result.append(character)
            }
        }
        return result
    }

    // MARK: Datum

    /// Häufige Windows-Zeitzonennamen (Outlook/Exchange) → IANA.
    static let windowsTimeZones: [String: String] = [
        "W. Europe Standard Time": "Europe/Berlin",
        "Central Europe Standard Time": "Europe/Budapest",
        "Central European Standard Time": "Europe/Warsaw",
        "Romance Standard Time": "Europe/Paris",
        "GMT Standard Time": "Europe/London",
        "Greenwich Standard Time": "Atlantic/Reykjavik",
        "E. Europe Standard Time": "Europe/Chisinau",
        "FLE Standard Time": "Europe/Kiev",
        "GTB Standard Time": "Europe/Bucharest",
        "Russian Standard Time": "Europe/Moscow",
        "Eastern Standard Time": "America/New_York",
        "Central Standard Time": "America/Chicago",
        "Mountain Standard Time": "America/Denver",
        "Pacific Standard Time": "America/Los_Angeles",
        "UTC": "UTC",
        "Coordinated Universal Time": "UTC"
    ]

    static func timeZone(for identifier: String) -> TimeZone? {
        var cleaned = identifier.trimmingCharacters(in: .whitespaces)
        if cleaned.hasPrefix("/") { cleaned.removeFirst() }
        if let zone = TimeZone(identifier: cleaned) { return zone }
        if let mapped = windowsTimeZones[cleaned] { return TimeZone(identifier: mapped) }
        return nil
    }

    /// Wandelt einen DATE- oder DATE-TIME-Wert um. Ganztägige Termine landen auf 12:00 Uhr Ortszeit.
    static func parseDate(_ rawValue: String, params: [String: String], calendar: Calendar) -> (date: Date, isAllDay: Bool)? {
        let value = rawValue.trimmingCharacters(in: .whitespaces)
        let characters = Array(value)
        func number(_ from: Int, _ length: Int) -> Int? {
            guard characters.count >= from + length else { return nil }
            return Int(String(characters[from..<(from + length)]))
        }
        guard let year = number(0, 4), let month = number(4, 2), let day = number(6, 2) else { return nil }

        let isDateOnly = params["VALUE"]?.uppercased() == "DATE" || !value.contains("T")
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day

        if isDateOnly {
            components.hour = 12
            return calendar.date(from: components).map { ($0, true) }
        }

        guard characters.count >= 13, characters[8] == "T",
              let hour = number(9, 2), let minute = number(11, 2) else { return nil }
        components.hour = hour
        components.minute = minute
        components.second = number(13, 2) ?? 0

        var zoneCalendar = calendar
        if value.uppercased().hasSuffix("Z") {
            zoneCalendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        } else if let tzid = params["TZID"], let zone = timeZone(for: tzid) {
            zoneCalendar.timeZone = zone
        }
        return zoneCalendar.date(from: components).map { ($0, false) }
    }

    // MARK: Wiederholung

    /// Vereinfacht eine RRULE auf Intervall + Einheit.
    static func parseRule(_ value: String, calendar: Calendar, now: Date) -> (rule: RepeatRule?, complex: Bool) {
        var parts: [String: String] = [:]
        for piece in value.split(separator: ";") {
            let keyValue = piece.split(separator: "=", maxSplits: 1)
            guard keyValue.count == 2 else { continue }
            parts[keyValue[0].trimmingCharacters(in: .whitespaces).uppercased()] =
                keyValue[1].trimmingCharacters(in: .whitespaces)
        }
        guard let frequency = parts["FREQ"]?.uppercased() else { return (nil, false) }

        let unit: IntervalUnit
        switch frequency {
        case "DAILY": unit = .day
        case "WEEKLY": unit = .week
        case "MONTHLY": unit = .month
        case "YEARLY": unit = .year
        default: return (nil, true)
        }

        // Bereits beendete Serien werden als einmalig behandelt.
        if let until = parts["UNTIL"], let end = parseDate(until, params: [:], calendar: calendar)?.date, end < now {
            return (nil, false)
        }

        let interval = max(1, Int(parts["INTERVAL"] ?? "1") ?? 1)

        // Einfache Zusätze, die nur den Starttag wiederholen, gelten nicht als komplex.
        func isSingle(_ key: String) -> Bool {
            guard let entry = parts[key] else { return true }
            return !entry.contains(",") && !entry.contains("-") && !(entry.first?.isNumber == true && key == "BYDAY")
        }
        let detailKeys = ["BYDAY", "BYMONTHDAY", "BYMONTH", "BYSETPOS", "BYWEEKNO", "BYYEARDAY", "BYHOUR", "BYMINUTE"]
        var complex = false
        for key in detailKeys where parts[key] != nil {
            switch (key, unit) {
            case ("BYDAY", .week), ("BYMONTHDAY", .month), ("BYMONTHDAY", .year), ("BYMONTH", .year):
                if !isSingle(key) { complex = true }
            default:
                complex = true
            }
        }
        return (RepeatRule(mode: .fixed, interval: interval, unit: unit), complex)
    }

    // MARK: Komponente → Termin

    static func makeEvent(from lines: [ContentLine], type: String, calendar: Calendar, now: Date) -> ICSEvent? {
        func first(_ name: String) -> ContentLine? { lines.first { $0.name == name } }

        if first("RECURRENCE-ID") != nil { return nil } // geänderte Einzeltermine einer Serie
        let status = first("STATUS")?.value.uppercased() ?? ""
        if status == "CANCELLED" { return nil }

        let isTodo = type == "VTODO"
        if isTodo && (status == "COMPLETED" || first("COMPLETED") != nil) { return nil }

        let dateLine = isTodo ? (first("DUE") ?? first("DTSTART")) : first("DTSTART")
        guard let dateLine, let parsed = parseDate(dateLine.value, params: dateLine.params, calendar: calendar) else {
            return nil
        }

        let summaryText = first("SUMMARY").map { unescape($0.value) }?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let notesText = first("DESCRIPTION").map { unescape($0.value) }?.trimmingCharacters(in: .whitespacesAndNewlines)
        let locationText = first("LOCATION").map { unescape($0.value) }?.trimmingCharacters(in: .whitespacesAndNewlines)

        var rule: RepeatRule?
        var complex = false
        if let rruleLine = first("RRULE") {
            let parsedRule = parseRule(rruleLine.value, calendar: calendar, now: now)
            rule = parsedRule.rule
            complex = parsedRule.complex
        }

        let uid = first("UID")?.value.trimmingCharacters(in: .whitespaces)
        return ICSEvent(
            uid: (uid?.isEmpty ?? true) ? nil : uid,
            summary: summaryText.isEmpty ? L("Ohne Titel", "Untitled") : summaryText,
            notes: (notesText?.isEmpty ?? true) ? nil : notesText,
            location: (locationText?.isEmpty ?? true) ? nil : locationText,
            start: parsed.date,
            isAllDay: parsed.isAllDay,
            rule: rule,
            hasComplexRecurrence: complex,
            isTodo: isTodo,
            durationMinutes: isTodo ? 0 : duration(first("DTEND"), first("DURATION"), start: parsed, calendar: calendar)
        )
    }

    /// Dauer aus DTEND oder DURATION. Ein einzelner ganzer Tag zählt nicht als Angabe.
    static func duration(_ end: ContentLine?, _ length: ContentLine?, start: (date: Date, isAllDay: Bool), calendar: Calendar) -> Int {
        if let end, let parsed = parseDate(end.value, params: end.params, calendar: calendar) {
            if start.isAllDay {
                // DTEND ist bei ganztägigen Terminen der Tag danach.
                let days = calendar.dayDistance(from: start.date, to: parsed.date)
                return days > 1 ? days * 1440 : 0
            }
            return max(0, Int(parsed.date.timeIntervalSince(start.date) / 60))
        }
        guard let value = length?.value.uppercased(), value.hasPrefix("P") else { return 0 }
        var total = 0, digits = ""
        for character in value.dropFirst() {
            if character.isNumber { digits.append(character); continue }
            let number = Int(digits) ?? 0
            digits = ""
            switch character {
            case "W": total += number * 7 * 1440
            case "D": total += number * 1440
            case "H": total += number * 60
            case "M": total += number
            default: break
            }
        }
        return start.isAllDay && total <= 1440 ? 0 : total
    }
}

// MARK: - Import-Kandidaten

/// Ein Termin, der aus einer externen Quelle (Kalender, Erinnerungen, ICS) übernommen werden kann.
public struct ImportCandidate: Identifiable, Hashable, Sendable {
    /// Stabile Kennung der Quelle (z. B. „ek:…“ oder „ics:…“) – verhindert doppelte Importe.
    public var id: String
    public var title: String
    public var notes: String?
    public var location: String?
    /// Erstes Vorkommen (Anker der Wiederholung).
    public var anchorDate: Date
    /// Nächster Termin ab heute (bei einmaligen Terminen = Anker).
    public var nextDate: Date
    public var isAllDay: Bool
    public var rule: RepeatRule
    public var hasComplexRecurrence: Bool
    public var sourceName: String
    public var colorHex: String?
    public var suggestedKind: ItemKind
    /// Dauer in Minuten, 0 = keine Angabe.
    public var durationMinutes: Int

    public init(
        id: String, title: String, notes: String?, location: String?, anchorDate: Date, nextDate: Date,
        isAllDay: Bool, rule: RepeatRule, hasComplexRecurrence: Bool, sourceName: String,
        colorHex: String?, suggestedKind: ItemKind, durationMinutes: Int = 0
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.location = location
        self.anchorDate = anchorDate
        self.nextDate = nextDate
        self.isAllDay = isAllDay
        self.rule = rule
        self.hasComplexRecurrence = hasComplexRecurrence
        self.sourceName = sourceName
        self.colorHex = colorHex
        self.suggestedKind = suggestedKind
        self.durationMinutes = durationMinutes
    }

    /// Zeitplan für den Import als `kind`.
    public func schedule(as kind: ItemKind, now: Date, calendar: Calendar) -> ItemSchedule {
        ItemSchedule(
            kind: kind,
            dueDate: nextDate,
            isAllDay: isAllDay,
            rule: rule,
            anchorDate: rule.isRepeating ? anchorDate : nextDate,
            createdAt: now
        )
    }

    /// Notizen inkl. Hinweis auf vereinfachte Wiederholungen (der Ort hat ein eigenes Feld).
    public var combinedNotes: String {
        var parts: [String] = []
        if let notes, !notes.isEmpty { parts.append(notes) }
        if hasComplexRecurrence {
            let ruleText = AppText.ruleDescription(rule)
            parts.append(L("Hinweis: Die Wiederholung wurde beim Import vereinfacht (\(ruleText)).",
                           "Note: The recurrence was simplified during import (\(ruleText))."))
        }
        return parts.joined(separator: "\n\n")
    }
}

public extension ICSEvent {
    /// Wandelt den Termin in einen Import-Kandidaten um (nächstes Vorkommen ab heute).
    func candidate(sourceName: String, now: Date, calendar: Calendar) -> ImportCandidate {
        let effectiveRule = rule ?? .once
        var next = start
        if effectiveRule.isRepeating {
            let reference = isAllDay ? calendar.startOfDay(for: now) : now
            next = Recurrence.firstOccurrence(onOrAfter: reference, anchor: start, rule: effectiveRule, calendar: calendar)
        }
        let identifier: String
        if let uid { identifier = "ics:\(uid)" } else { identifier = "ics:\(summary)@\(Int(start.timeIntervalSince1970))" }
        return ImportCandidate(
            id: identifier,
            title: summary,
            notes: notes,
            location: location,
            anchorDate: start,
            nextDate: next,
            isAllDay: isAllDay,
            rule: effectiveRule,
            hasComplexRecurrence: hasComplexRecurrence,
            sourceName: sourceName,
            colorHex: nil,
            suggestedKind: isTodo ? .task : .event,
            durationMinutes: durationMinutes
        )
    }
}

public extension ImportCandidate {
    /// Als Entwurf für die Teilen-Funktion.
    var parsedEntry: ParsedEntry {
        ParsedEntry(
            title: title, date: nextDate, isAllDay: isAllDay, durationMinutes: durationMinutes, rule: rule,
            kind: suggestedKind, location: location ?? "", notes: combinedNotes
        )
    }
}
