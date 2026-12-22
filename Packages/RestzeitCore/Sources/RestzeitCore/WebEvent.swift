import Foundation

/// Liest Veranstaltungen, die Webseiten für Suchmaschinen maschinenlesbar mitliefern (schema.org als JSON-LD).
///
/// Konzerthäuser, Ticketportale und Vereine nutzen das häufig. Titel, Beginn, Dauer und Ort sind dann
/// eindeutig und müssen nicht aus dem Fließtext geraten werden.
public enum WebEvent {
    public static func entries(jsonLD blocks: [String], link: String = "", now: Date, calendar: Calendar) -> [ParsedEntry] {
        var result: [ParsedEntry] = []
        for block in blocks {
            guard let data = block.data(using: .utf8), let json = try? JSONSerialization.jsonObject(with: data) else { continue }
            collect(json, depth: 0, link: link, calendar: calendar, into: &result)
        }
        // Doppelte entfernen, Kommendes zuerst; reine Vergangenheit nur, wenn es nichts anderes gibt.
        var seen = Set<String>()
        let unique = result.filter { seen.insert("\($0.title)|\($0.date?.timeIntervalSince1970 ?? 0)").inserted }
        let today = calendar.startOfDay(for: now)
        let upcoming = unique.filter { ($0.date ?? now) >= today }
        return (upcoming.isEmpty ? unique : upcoming).sorted { ($0.date ?? .distantFuture) < ($1.date ?? .distantFuture) }
    }

    private static func collect(_ value: Any, depth: Int, link: String, calendar: Calendar, into result: inout [ParsedEntry]) {
        guard depth < 6 else { return }
        if let list = value as? [Any] {
            for entry in list { collect(entry, depth: depth + 1, link: link, calendar: calendar, into: &result) }
        } else if let object = value as? [String: Any] {
            if isEvent(object["@type"]), let entry = entry(from: object, link: link, calendar: calendar) {
                result.append(entry)
                return
            }
            for key in ["@graph", "itemListElement", "item", "event", "events", "subEvent", "mainEntity"] {
                if let nested = object[key] { collect(nested, depth: depth + 1, link: link, calendar: calendar, into: &result) }
            }
        }
    }

    /// „Event“, „MusicEvent“, „TheaterEvent“, „Festival“ …
    private static func isEvent(_ type: Any?) -> Bool {
        let names = (type as? [String]) ?? [(type as? String) ?? ""]
        return names.contains { $0.hasSuffix("Event") || $0 == "Festival" }
    }

    private static func entry(from object: [String: Any], link: String, calendar: Calendar) -> ParsedEntry? {
        let title = text(object["name"])
        guard !title.isEmpty, let start = date(object["startDate"], calendar: calendar) else { return nil }
        var duration = 0
        if let end = date(object["endDate"], calendar: calendar), end.date > start.date {
            if start.isAllDay || end.isAllDay {
                let days = calendar.dayDistance(from: start.date, to: end.date) + 1
                duration = start.isAllDay && days > 1 ? days * 1440 : 0
            } else {
                duration = Int(end.date.timeIntervalSince(start.date) / 60)
            }
        }
        let own = text(object["url"])
        return ParsedEntry(
            title: title, date: start.date, isAllDay: start.isAllDay, durationMinutes: duration, kind: .event,
            location: place(object["location"]), link: own.lowercased().hasPrefix("http") ? own : link,
            notes: String(text(object["description"]).prefix(2000))
        )
    }

    private static func place(_ value: Any?) -> String {
        if let list = value as? [Any] { return place(list.first) }
        if let name = value as? String { return clean(name) }
        guard let object = value as? [String: Any] else { return "" }
        var parts = [text(object["name"])]
        if let address = object["address"] as? [String: Any] {
            parts.append(text(address["streetAddress"]))
            parts.append([text(address["postalCode"]), text(address["addressLocality"])].filter { !$0.isEmpty }.joined(separator: " "))
        } else {
            parts.append(text(object["address"]))
        }
        var result: [String] = []
        for part in parts where !part.isEmpty && !result.contains(where: { $0.contains(part) }) { result.append(part) }
        return result.joined(separator: ", ")
    }

    private static func text(_ value: Any?) -> String {
        if let list = value as? [Any] { return text(list.first) }
        return clean((value as? String) ?? "")
    }

    /// Lesbarer Text einer HTML-Datei, Absätze bleiben Zeilen.
    public static func plainText(_ html: String) -> String {
        html
            .replacingOccurrences(of: "(?is)<(script|style|head)\\b.*?</\\1>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "(?i)<(br|/p|/div|/li|/tr|/h[1-6])\\b[^>]*>", with: "\n", options: .regularExpression)
            .split(separator: "\n")
            .map { clean(String($0)) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    /// Entfernt HTML-Reste und mehrfache Leerzeichen.
    static func clean(_ text: String) -> String {
        var result = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        for (entity, plain) in [("&amp;", "&"), ("&quot;", "\""), ("&#39;", "'"), ("&#039;", "'"), ("&nbsp;", " "), ("&ndash;", "–"),
                                ("&auml;", "ä"), ("&ouml;", "ö"), ("&uuml;", "ü"), ("&szlig;", "ß"), ("&Auml;", "Ä"), ("&Ouml;", "Ö"), ("&Uuml;", "Ü")] {
            result = result.replacingOccurrences(of: entity, with: plain)
        }
        return result.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// ISO 8601: „2026-12-31“, „2026-12-31T20:00“, „2026-12-31T20:00:00+01:00“, „…Z“.
    /// Ohne Zeitzone gilt die Ortszeit. Mitternacht ohne weitere Angabe steht meist für „ganztägig“.
    static func date(_ value: Any?, calendar: Calendar) -> (date: Date, isAllDay: Bool)? {
        let raw = text(value)
        guard let match = Scratch(raw).first(pattern) else { return nil }
        guard let year = match.int(1), let month = match.int(2), let day = match.int(3) else { return nil }
        var parts = DateComponents(year: year, month: month, day: day)
        guard let hour = match.int(4), let minute = match.int(5) else {
            parts.hour = 12
            return calendar.date(from: parts).map { ($0, true) }
        }
        parts.hour = hour
        parts.minute = minute
        var zoned = calendar
        if let zone = match.groups[6], !zone.isEmpty {
            if zone.uppercased() == "Z" {
                zoned.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
            } else {
                let digits = zone.filter(\.isNumber)
                let hours = Int(digits.prefix(2)) ?? 0, minutes = Int(digits.dropFirst(2)) ?? 0
                let seconds = (hours * 3600 + minutes * 60) * (zone.hasPrefix("-") ? -1 : 1)
                zoned.timeZone = TimeZone(secondsFromGMT: seconds) ?? calendar.timeZone
            }
        }
        guard let date = zoned.date(from: parts) else { return nil }
        if hour == 0 && minute == 0 && calendar.component(.hour, from: date) == 0 { return (calendar.noon(of: date), true) }
        return (date, false)
    }

    private static let pattern: NSRegularExpression = {
        do {
            return try NSRegularExpression(pattern: "^(\\d{4})-(\\d{2})-(\\d{2})(?:[T ](\\d{2}):(\\d{2})(?::\\d{2}(?:\\.\\d+)?)?\\s?(Z|z|[+-]\\d{2}:?\\d{2})?)?")
        } catch {
            preconditionFailure("Ungültiges Muster")
        }
    }()
}
