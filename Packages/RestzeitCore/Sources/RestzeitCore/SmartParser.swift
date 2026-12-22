import Foundation

/// Aus einem Text erkannte Angaben für einen neuen Eintrag.
public struct ParsedEntry: Codable, Equatable, Sendable {
    public var title: String
    /// Termin (ganztägig auf 12:00 Uhr), `nil` = ohne Termin.
    public var date: Date?
    public var isAllDay: Bool
    public var durationMinutes: Int
    public var rule: RepeatRule
    public var kind: ItemKind
    public var location: String
    public var link: String
    public var contact: String
    public var notes: String
    public var priority: ItemPriority
    /// Name einer vorhandenen Liste („#Haushalt“).
    public var listName: String?

    public init(
        title: String = "", date: Date? = nil, isAllDay: Bool = true, durationMinutes: Int = 0, rule: RepeatRule = .once,
        kind: ItemKind = .task, location: String = "", link: String = "", contact: String = "", notes: String = "",
        priority: ItemPriority = .none, listName: String? = nil
    ) {
        self.title = title
        self.date = date
        self.isAllDay = isAllDay
        self.durationMinutes = durationMinutes
        self.rule = rule
        self.kind = kind
        self.location = location
        self.link = link
        self.contact = contact
        self.notes = notes
        self.priority = priority
        self.listName = listName
    }

    public var details: EntryDetails {
        EntryDetails(location: location, link: link, contact: contact, priority: priority, durationMinutes: durationMinutes)
    }

    public func schedule(createdAt: Date) -> ItemSchedule {
        guard let date else { return .unscheduled(kind: kind, createdAt: createdAt) }
        return ItemSchedule(kind: kind, dueDate: date, isAllDay: isAllDay, rule: rule, anchorDate: date, createdAt: createdAt)
    }
}

/// Erkennt Termin, Uhrzeit, Wiederholung, Ort, Link, Kontakt und Priorität in Texten.
///
/// - `quick`: eine getippte oder gesprochene Zeile („Morgen 15 Uhr Zahnarzt @Hauptstr. 5“).
///   Erkanntes wird aus dem Titel entfernt.
/// - `document`: geteilter Text aus Mail, Nachrichten, Webseiten, Bildern oder PDFs.
///   Der Titel ist die erste brauchbare Zeile, der ganze Text landet in den Notizen.
///
/// Läuft vollständig auf dem Gerät und kennt deutsche und englische Schreibweisen.
public enum SmartParser {

    public static func quick(_ text: String, now: Date, calendar: Calendar, lists: [String] = []) -> ParsedEntry {
        var entry = ParsedEntry()
        var rest = Scratch(text.replacingOccurrences(of: "\n", with: " "))

        if let link = rest.take(Patterns.link) { entry.link = normalizedLink(link.text) }
        if let mail = rest.take(Patterns.mail) { entry.contact = mail.text }
        if entry.contact.isEmpty, let phone = rest.take(Patterns.phone) { entry.contact = tidy(phone.text) }

        if let tag = rest.first(Patterns.hashtag) {
            let name = tag.groups[1] ?? ""
            if let match = lists.first(where: { $0.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame })
                ?? lists.first(where: { $0.lowercased().hasPrefix(name.lowercased()) }) {
                entry.listName = match
                rest.remove(tag.range)
            }
        }
        if let marks = rest.take(Patterns.priority) {
            entry.priority = ItemPriority(rawValue: min(3, marks.text.filter { $0 == "!" }.count)) ?? .high
        }

        if let place = rest.take(Patterns.atPlace) {
            entry.location = tidy(place.groups[1] ?? "")
        } else if let labeled = rest.take(Patterns.labeledPlace) {
            entry.location = tidy(labeled.groups[1] ?? "")
        } else if let address = rest.take(Patterns.address) ?? rest.take(Patterns.englishAddress) {
            entry.location = tidy(address.groups[1] ?? address.text)
        } else if let street = rest.take(Patterns.street) {
            entry.location = tidy(street.groups[1] ?? street.groups[2] ?? "")
        }

        let repeating = takeRule(&rest, now: now, calendar: calendar)
        entry.rule = repeating.rule

        let time = takeTime(&rest)
        var day = takeDay(&rest, now: now, calendar: calendar) ?? repeating.day
        var clock = time?.clock
        if clock == nil, let part = takeDayPart(&rest, afterDay: day != nil) { clock = part }

        if let relative = takeRelativeTime(&rest, now: now) {
            // „in 20 Minuten“, „in 3 Stunden“
            entry.date = relative
            entry.isAllDay = false
        } else if let clock {
            if day == nil {
                let today = calendar.date(on: now, hour: clock.hour, minute: clock.minute)
                day = today > now ? now : calendar.date(byAdding: .day, value: 1, to: now)
            }
            entry.date = calendar.date(on: day ?? now, hour: clock.hour, minute: clock.minute)
            entry.isAllDay = false
            entry.durationMinutes = time?.duration ?? 0
        } else if let day {
            entry.date = calendar.noon(of: day)
        } else if entry.rule.isRepeating {
            // „täglich Tabletten nehmen“: beginnt heute.
            entry.date = calendar.noon(of: now)
        }

        let original = tidy(text)
        entry.title = cleanTitle(rest.text)
        if entry.title.isEmpty { entry.title = original }
        entry.kind = suggestedKind(title: original, hasDate: entry.date != nil, hasRange: entry.durationMinutes > 0, rule: entry.rule)
        if entry.date == nil { entry.rule = .once }
        return entry
    }

    /// - Parameter title: Betreff oder Seitentitel, falls die Quelle einen mitliefert.
    public static func document(_ text: String, title: String? = nil, link: String? = nil, now: Date, calendar: Calendar) -> ParsedEntry {
        let clean = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // Kurze einzeilige Texte wie eine getippte Zeile behandeln.
        if !clean.contains("\n"), clean.count <= 120, (title ?? "").isEmpty, !clean.isEmpty {
            var entry = quick(clean, now: now, calendar: calendar)
            if entry.link.isEmpty, let link { entry.link = normalizedLink(link) }
            return entry
        }

        var entry = ParsedEntry()
        let scratch = Scratch(clean)
        entry.link = link.map(normalizedLink) ?? scratch.first(Patterns.link).map { normalizedLink($0.text) } ?? ""
        entry.contact = scratch.first(Patterns.mail)?.text ?? scratch.first(Patterns.phone).map { tidy($0.text) } ?? ""
        entry.location = tidy(scratch.first(Patterns.labeledPlaceLine)?.groups[1] ?? scratch.first(Patterns.address).map { $0.groups[1] ?? $0.text } ?? "")

        if let found = bestDate(in: clean, now: now, calendar: calendar) {
            entry.date = found.date
            entry.isAllDay = found.isAllDay
            entry.durationMinutes = found.duration
        }
        entry.title = documentTitle(clean, hint: title)
        entry.notes = String(clean.prefix(6000))
        if entry.notes == entry.title { entry.notes = "" }
        entry.kind = suggestedKind(title: entry.title, hasDate: entry.date != nil, hasRange: entry.durationMinutes > 0, rule: .once)
        return entry
    }

    // MARK: - Wiederholung

    static func takeRule(_ rest: inout Scratch, now: Date, calendar: Calendar) -> (rule: RepeatRule, day: Date?) {
        var mode = RepeatMode.fixed
        if rest.take(Patterns.afterCompletion) != nil { mode = .afterCompletion }

        if let match = rest.take(Patterns.everyWeekday), let weekday = Names.weekday(match.groups[1] ?? "") {
            let day = nextWeekday(weekday, after: now, includingToday: true, calendar: calendar)
            return (RepeatRule(mode: mode, interval: 1, unit: .week), day)
        }
        if let match = rest.take(Patterns.everyInterval) {
            let count = Names.number(match.groups[1] ?? "") ?? 1
            if let unit = Names.unit(match.groups[2] ?? "") {
                return (RepeatRule(mode: mode, interval: count, unit: unit), nil)
            }
        }
        if mode == .afterCompletion, let match = rest.take(Patterns.bareInterval),
           let count = Names.number(match.groups[1] ?? ""), let unit = Names.unit(match.groups[2] ?? "") {
            // „3 Monate nach Erledigung“
            return (RepeatRule(mode: mode, interval: count, unit: unit), nil)
        }
        let words: [(NSRegularExpression, Int, IntervalUnit)] = [
            (Patterns.quarterly, 3, .month), (Patterns.halfYearly, 6, .month),
            (Patterns.daily, 1, .day), (Patterns.weekly, 1, .week), (Patterns.monthly, 1, .month), (Patterns.yearly, 1, .year)
        ]
        for (pattern, interval, unit) in words where rest.take(pattern) != nil {
            return (RepeatRule(mode: mode, interval: interval, unit: unit), nil)
        }
        return (.once, nil)
    }

    // MARK: - Datum

    static func takeDay(_ rest: inout Scratch, now: Date, calendar: Calendar) -> Date? {
        for (pattern, resolve) in dayPatterns {
            if let match = rest.first(pattern), let date = resolve(match, now, calendar) {
                rest.remove(match.range)
                return date
            }
        }
        return nil
    }

    typealias DayResolver = (Match, Date, Calendar) -> Date?

    /// Reihenfolge = Vorrang: genaue Angaben vor ungefähren.
    static let dayPatterns: [(NSRegularExpression, DayResolver)] = [
        (Patterns.isoDate, { m, _, c in makeDate(year: m.int(1), month: m.int(2), day: m.int(3), calendar: c) }),
        (Patterns.numericDate, { m, now, c in
            resolve(day: m.int(1), month: m.int(2), year: m.int(3), now: now, calendar: c)
        }),
        (Patterns.numericDateWithLead, { m, now, c in
            resolve(day: m.int(1), month: m.int(2), year: nil, now: now, calendar: c)
        }),
        (Patterns.slashDate, { m, now, c in
            // 24/12/2026 oder 12/24/2026
            guard let a = m.int(1), let b = m.int(2) else { return nil }
            return b > 12 ? resolve(day: b, month: a, year: m.int(3), now: now, calendar: c)
                          : resolve(day: a, month: b, year: m.int(3), now: now, calendar: c)
        }),
        (Patterns.dayMonthName, { m, now, c in
            resolve(day: m.int(1), month: Names.month(m.groups[2] ?? ""), year: m.int(3), now: now, calendar: c)
        }),
        (Patterns.monthNameDay, { m, now, c in
            resolve(day: m.int(2), month: Names.month(m.groups[1] ?? ""), year: m.int(3), now: now, calendar: c)
        }),
        (Patterns.dayAfterTomorrow, { _, now, c in c.date(byAdding: .day, value: 2, to: now) }),
        (Patterns.tomorrow, { _, now, c in c.date(byAdding: .day, value: 1, to: now) }),
        (Patterns.today, { _, now, _ in now }),
        (Patterns.inDays, { m, now, c in
            guard let count = Names.number(m.groups[1] ?? ""), let unit = Names.unit(m.groups[2] ?? "") else { return nil }
            return c.adding(unit, value: count, to: now)
        }),
        (Patterns.nextWeekWeekday, { m, now, c in
            guard let weekday = Names.weekday(m.groups[1] ?? m.groups[2] ?? ""),
                  let monday = startOfNextWeek(now: now, calendar: c) else { return nil }
            return nextWeekday(weekday, after: monday, includingToday: true, calendar: c)
        }),
        (Patterns.weekday, { m, now, c in
            Names.weekday(m.groups[1] ?? "").map { nextWeekday($0, after: now, includingToday: false, calendar: c) }
        }),
        (Patterns.nextWeek, { _, now, c in startOfNextWeek(now: now, calendar: c) }),
        (Patterns.weekend, { _, now, c in nextWeekday(7, after: now, includingToday: true, calendar: c) })
    ]

    static func makeDate(year: Int?, month: Int?, day: Int?, calendar: Calendar) -> Date? {
        guard let year, let month, let day, (1...12).contains(month), (1...31).contains(day) else { return nil }
        var parts = DateComponents()
        parts.year = year
        parts.month = month
        parts.day = day
        parts.hour = 12
        guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day else { return nil }
        return date
    }

    /// Ohne Jahr: der nächste passende Tag ab heute.
    static func resolve(day: Int?, month: Int?, year: Int?, now: Date, calendar: Calendar) -> Date? {
        if let year {
            return makeDate(year: year < 100 ? 2000 + year : year, month: month, day: day, calendar: calendar)
        }
        let current = calendar.component(.year, from: now)
        guard let date = makeDate(year: current, month: month, day: day, calendar: calendar) else {
            return makeDate(year: current + 1, month: month, day: day, calendar: calendar)
        }
        if calendar.dayDistance(from: now, to: date) >= 0 { return date }
        return makeDate(year: current + 1, month: month, day: day, calendar: calendar)
    }

    static func nextWeekday(_ weekday: Int, after date: Date, includingToday: Bool, calendar: Calendar) -> Date {
        let current = calendar.component(.weekday, from: date)
        var offset = (weekday - current + 7) % 7
        if offset == 0 && !includingToday { offset = 7 }
        return calendar.date(byAdding: .day, value: offset, to: date) ?? date
    }

    /// Montag der nächsten Woche.
    static func startOfNextWeek(now: Date, calendar: Calendar) -> Date? {
        let next = nextWeekday(2, after: now, includingToday: false, calendar: calendar)
        return calendar.noon(of: next)
    }

    // MARK: - Uhrzeit

    struct Clock: Equatable {
        var hour: Int
        var minute: Int
        var minutes: Int { hour * 60 + minute }
    }

    static func takeTime(_ rest: inout Scratch) -> (clock: Clock, duration: Int)? {
        guard let found = findTime(in: rest) else { return nil }
        rest.remove(found.range)
        return (found.clock, found.duration)
    }

    static func findTime(in scratch: Scratch) -> (clock: Clock, duration: Int, range: NSRange)? {
        func clock(_ hour: Int?, _ minute: Int?, _ suffix: String? = nil) -> Clock? {
            guard var hour else { return nil }
            let minute = minute ?? 0
            if let suffix = suffix?.lowercased() {
                guard (1...12).contains(hour) else { return nil }
                if suffix.hasPrefix("p") && hour < 12 { hour += 12 }
                if suffix.hasPrefix("a") && hour == 12 { hour = 0 }
            }
            if hour == 24 && minute == 0 { hour = 0 }
            guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
            return Clock(hour: hour, minute: minute)
        }
        func duration(_ from: Clock, _ to: Clock) -> Int {
            let minutes = to.minutes - from.minutes
            return minutes > 0 ? minutes : minutes + 1440
        }
        if let m = scratch.first(Patterns.timeRange),
           let start = clock(m.int(1), m.int(2)), let end = clock(m.int(3), m.int(4)) {
            return (start, duration(start, end), m.range)
        }
        if let m = scratch.first(Patterns.hourRange), let start = clock(m.int(1), nil), let end = clock(m.int(2), nil) {
            return (start, duration(start, end), m.range)
        }
        if let m = scratch.first(Patterns.amPm), let value = clock(m.int(1), m.int(2), m.groups[3] ?? nil) {
            return (value, 0, m.range)
        }
        if let m = scratch.first(Patterns.halfPast), let hour = Names.number(m.groups[1] ?? ""), (1...24).contains(hour) {
            return (Clock(hour: (hour + 23) % 24, minute: 30), 0, m.range)
        }
        for pattern in [Patterns.colonTime, Patterns.dotTime, Patterns.oClock, Patterns.atHour] {
            if let m = scratch.first(pattern), let value = clock(m.int(1), m.int(2)) {
                return (value, 0, m.range)
            }
        }
        return nil
    }

    /// „in 20 Minuten“, „in 2 Stunden“
    static func takeRelativeTime(_ rest: inout Scratch, now: Date) -> Date? {
        guard let match = rest.first(Patterns.inMinutes), let count = Names.number(match.groups[1] ?? "") else { return nil }
        let isHours = (match.groups[2] ?? "").lowercased().hasPrefix("st") || (match.groups[2] ?? "").lowercased().hasPrefix("h")
        rest.remove(match.range)
        let seconds = TimeInterval(count * (isHours ? 3600 : 60))
        // Auf volle Minuten runden, damit der Eintrag nicht mit Sekunden gespeichert wird.
        return Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + seconds) / 60).rounded() * 60)
    }

    /// „abends“, „früh“, „nachmittags“ …
    static func takeDayPart(_ rest: inout Scratch, afterDay: Bool) -> Clock? {
        guard let match = rest.first(afterDay ? Patterns.dayPart : Patterns.dayPartAdverb) else { return nil }
        let word = (match.groups[1] ?? "").lowercased()
        rest.remove(match.range)
        if word.hasPrefix("früh") || word.hasPrefix("morgen") || word.hasPrefix("morning") { return Clock(hour: 8, minute: 0) }
        if word.hasPrefix("vormittag") { return Clock(hour: 10, minute: 0) }
        if word.hasPrefix("nachmittag") || word.hasPrefix("afternoon") { return Clock(hour: 15, minute: 0) }
        if word.hasPrefix("mittag") || word.hasPrefix("noon") { return Clock(hour: 12, minute: 0) }
        return Clock(hour: 19, minute: 0)
    }

    // MARK: - Geteilte Texte

    /// Bestes Datum in einem längeren Text: das erste kommende mit Uhrzeit in der Nähe, sonst das erste kommende.
    static func bestDate(in text: String, now: Date, calendar: Calendar) -> (date: Date, isAllDay: Bool, duration: Int)? {
        struct Candidate { var date: Date; var range: NSRange }
        var candidates: [Candidate] = []
        let source = text as NSString
        for (pattern, resolve) in dayPatterns {
            for match in Scratch(text).all(pattern) {
                guard let date = resolve(match, now, calendar), calendar.dayDistance(from: now, to: date) >= 0 else { continue }
                let overlaps = candidates.contains { NSIntersectionRange($0.range, match.range).length > 0 }
                if !overlaps { candidates.append(Candidate(date: date, range: match.range)) }
            }
        }
        candidates.sort { $0.range.location < $1.range.location }

        func time(near range: NSRange) -> (clock: Clock, duration: Int)? {
            let end = NSMaxRange(range)
            let after = NSRange(location: end, length: min(60, source.length - end))
            if let found = findTime(in: Scratch(source.substring(with: after))) { return (found.clock, found.duration) }
            let start = max(0, range.location - 30)
            let before = NSRange(location: start, length: range.location - start)
            if let found = findTime(in: Scratch(source.substring(with: before))) { return (found.clock, found.duration) }
            return nil
        }
        for candidate in candidates {
            if let time = time(near: candidate.range) {
                return (calendar.date(on: candidate.date, hour: time.clock.hour, minute: time.clock.minute), false, time.duration)
            }
        }
        return candidates.first.map { (calendar.noon(of: $0.date), true, 0) }
    }

    static func documentTitle(_ text: String, hint: String?) -> String {
        if let hint {
            let title = stripMailPrefix(tidy(hint))
            if !title.isEmpty { return String(title.prefix(120)) }
        }
        for line in text.split(separator: "\n") {
            let candidate = stripMailPrefix(tidy(String(line)))
            guard candidate.count >= 3, candidate.rangeOfCharacter(from: .letters) != nil else { continue }
            if Scratch(candidate).first(Patterns.greeting) != nil { continue }
            var scratch = Scratch(candidate)
            _ = scratch.take(Patterns.link)
            let remaining = tidy(scratch.text)
            guard remaining.count >= 3 else { continue }
            if remaining.count <= 90 { return remaining }
            // Lange Zeile: bis zum Satzende bzw. zur letzten Wortgrenze kürzen.
            let short = String(remaining.prefix(90))
            if let stop = short.range(of: ". ") { return String(short[..<stop.lowerBound]) }
            if let space = short.range(of: " ", options: .backwards) { return String(short[..<space.lowerBound]) + " …" }
            return short
        }
        return L("Geteilter Inhalt", "Shared content")
    }

    static func stripMailPrefix(_ text: String) -> String {
        var scratch = Scratch(text)
        while let match = scratch.first(Patterns.mailPrefix) { scratch.remove(match.range) }
        return tidy(scratch.text)
    }

    // MARK: - Titel

    static func cleanTitle(_ text: String) -> String {
        var scratch = Scratch(tidy(text))
        var wasDictated = false
        while let match = scratch.first(Patterns.dictationLead), match.range.length > 0 {
            scratch.remove(match.range)
            scratch = Scratch(tidy(scratch.text))
            wasDictated = true
        }
        // „Erinnere mich daran, den Filter zu wechseln“ → „Filter wechseln“
        if wasDictated, let verb = scratch.first(Patterns.trailingInfinitive), let word = verb.groups[1] {
            scratch.remove(verb.range)
            scratch = Scratch(tidy(scratch.text) + " " + word)
        }
        var title = tidy(scratch.text)
        // Übrig gebliebene Verbindungswörter an den Rändern („am“, „um“, „bis“ …).
        while let match = Scratch(title).first(Patterns.danglingWord) {
            var cut = Scratch(title)
            cut.remove(match.range)
            let next = tidy(cut.text)
            if next == title { break }
            title = next
        }
        guard let first = title.first else { return "" }
        return first.uppercased() + title.dropFirst()
    }

    static func suggestedKind(title: String, hasDate: Bool, hasRange: Bool, rule: RepeatRule) -> ItemKind {
        guard hasDate, rule.mode != .afterCompletion else { return .task }
        if hasRange { return .event }
        return Scratch(title).first(Patterns.eventWord) != nil ? .event : .task
    }

    static func normalizedLink(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)>]}\"'„“").union(.whitespacesAndNewlines))
        return trimmed.lowercased().hasPrefix("www.") ? "https://" + trimmed : trimmed
    }

    /// Mehrfache Leerzeichen und Satzzeichen an den Rändern entfernen.
    static func tidy(_ text: String) -> String {
        let collapsed = text.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" || $0 == "\u{00A0}" }).joined(separator: " ")
        let edges = CharacterSet(charactersIn: ",;:-–—|·").union(.whitespacesAndNewlines)
        var result = collapsed.trimmingCharacters(in: edges)
        for (from, to) in [(" ,", ","), (" .", "."), (",,", ","), (" :", ":")] {
            result = result.replacingOccurrences(of: from, with: to)
        }
        return result.trimmingCharacters(in: edges)
    }
}

// MARK: - Werkzeug

/// Treffer eines Musters mit seinen Gruppen.
struct Match {
    var text: String
    var range: NSRange
    var groups: [String?]

    func int(_ index: Int) -> Int? {
        guard index < groups.count, let text = groups[index] else { return nil }
        return Int(text)
    }
}

/// Text, aus dem erkannte Stellen nach und nach entfernt werden.
struct Scratch {
    private(set) var text: String

    init(_ text: String) { self.text = text }

    func all(_ pattern: NSRegularExpression) -> [Match] {
        let source = text as NSString
        return pattern.matches(in: text, options: [], range: NSRange(location: 0, length: source.length)).map { result in
            let groups: [String?] = (0..<result.numberOfRanges).map { index in
                let range = result.range(at: index)
                return range.location == NSNotFound ? nil : source.substring(with: range)
            }
            return Match(text: source.substring(with: result.range), range: result.range, groups: groups)
        }
    }

    func first(_ pattern: NSRegularExpression) -> Match? { all(pattern).first }

    mutating func remove(_ range: NSRange) {
        text = (text as NSString).replacingCharacters(in: range, with: " ")
    }

    mutating func take(_ pattern: NSRegularExpression) -> Match? {
        guard let match = first(pattern) else { return nil }
        remove(match.range)
        return match
    }
}

/// Wochentage, Monate, Einheiten und Zahlwörter in beiden Sprachen.
enum Names {
    static let weekdays: [(names: [String], number: Int)] = [
        (["sonntag", "sunday"], 1), (["montag", "monday"], 2), (["dienstag", "tuesday"], 3), (["mittwoch", "wednesday"], 4),
        (["donnerstag", "thursday"], 5), (["freitag", "friday"], 6), (["samstag", "sonnabend", "saturday"], 7)
    ]

    static func weekday(_ text: String) -> Int? {
        let key = text.lowercased()
        return weekdays.first { $0.names.contains { key.hasPrefix($0) } }?.number
    }

    static let monthPrefixes: [(prefixes: [String], number: Int)] = [
        (["jan", "jän"], 1), (["feb"], 2), (["mär", "mar", "mrz"], 3), (["apr"], 4), (["mai", "may"], 5), (["jun"], 6),
        (["jul"], 7), (["aug"], 8), (["sep"], 9), (["okt", "oct"], 10), (["nov"], 11), (["dez", "dec"], 12)
    ]

    static func month(_ text: String) -> Int? {
        let key = text.lowercased()
        return monthPrefixes.first { $0.prefixes.contains { key.hasPrefix($0) } }?.number
    }

    static func unit(_ text: String) -> IntervalUnit? {
        let key = text.lowercased()
        if key.hasPrefix("tag") || key.hasPrefix("day") { return .day }
        if key.hasPrefix("woche") || key.hasPrefix("week") { return .week }
        if key.hasPrefix("monat") || key.hasPrefix("month") { return .month }
        if key.hasPrefix("jahr") || key.hasPrefix("year") { return .year }
        return nil
    }

    static let numbers: [String: Int] = [
        "ein": 1, "eine": 1, "einem": 1, "einer": 1, "einen": 1, "eins": 1, "zwei": 2, "drei": 3, "vier": 4, "fünf": 5,
        "sechs": 6, "sieben": 7, "acht": 8, "neun": 9, "zehn": 10, "elf": 11, "zwölf": 12,
        "a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
        "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "other": 2
    ]

    static func number(_ text: String) -> Int? {
        let key = text.lowercased().trimmingCharacters(in: .whitespaces)
        return Int(key) ?? numbers[key]
    }
}

/// Alle Muster an einer Stelle. `\b` funktioniert in ICU auch vor Umlauten.
enum Patterns {
    private static func make(_ pattern: String, caseSensitive: Bool = false) -> NSRegularExpression {
        var options: NSRegularExpression.Options = [.anchorsMatchLines]
        if !caseSensitive { options.insert(.caseInsensitive) }
        do {
            return try NSRegularExpression(pattern: pattern, options: options)
        } catch {
            preconditionFailure("Ungültiges Muster: \(pattern)")
        }
    }

    private static let weekdayNames = "montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonnabend|sonntag|monday|tuesday|wednesday|thursday|friday|saturday|sunday"
    private static let weekdayShort = "mo|di|mi|do|fr|sa|so|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun"
    private static let monthNames = "januar|january|jänner|jan|februar|february|feb|märz|march|mär|mrz|mar|april|apr|mai|may|juni|june|jun|juli|july|jul|august|aug|september|sept|sep|oktober|october|okt|oct|november|nov|dezember|december|dez|dec"
    private static let numberWords = "ein(?:e[mnr]?|s)?|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|an?|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve"
    private static let units = "tag(?:e[ns]?)?|days?|wochen?|weeks?|monat(?:e[ns]?)?|months?|jahr(?:e[ns]?)?|years?"
    /// Wochentag und Vorwort vor einem Datum gehören zum Datum („am Fr., den 24.12.“).
    private static let lead = "(?:\\b(?:am|bis|ab|vom|zum|on|by|until|from|the)\\s+)?(?:\\b(?:\(weekdayNames)|\(weekdayShort))\\b\\.?,?\\s*)?(?:\\b(?:den|dem|the)\\s+)?"

    static let link = make("(?:https?://|www\\.)[^\\s<>\"]+")
    static let mail = make("[a-z0-9._%+-]+@[a-z0-9.-]+\\.[a-z]{2,}")
    static let phone = make("(?:(?:\\btel\\.?|\\btelefon|\\bphone|\\bmobil)\\s*:?\\s*)?(?<![\\d.:/-])(?:\\+\\d{1,3}|00\\d{2}|0\\d{2,5})[\\s/()-]{0,3}\\d(?:[\\s/-]?\\d){4,11}(?![\\d.:])")
    static let hashtag = make("(?<!\\S)#([\\p{L}\\p{N}_-]+)")
    static let priority = make("(?<!\\S)!{1,3}(?!\\S)")

    static let atPlace = make("(?<!\\S)@\\s?([^,;@]+)")
    static let labeledPlace = make("\\b(?:ort|treffpunkt|adresse|wo|location|venue|where|address)\\s*:\\s*([^;]+)$")
    static let labeledPlaceLine = make("^\\s*(?:ort|treffpunkt|veranstaltungsort|adresse|wo|location|venue|where|address)\\s*:\\s*(.+)$")
    static let address = make("(?:\\b(?:in\\s+der|in\\s+die|in|an\\s+der|at)\\s+)?((?:\\b\\p{Lu}[\\p{L}.-]*[ -]){0,3}\\b\\p{Lu}[\\p{L}-]*(?:straße|strasse|str\\.|allee|platz|weg|damm|ufer|gasse|ring|chaussee|\\sStraße|\\sStr\\.|\\sAllee|\\sPlatz|\\sWeg|\\sDamm|\\sUfer|\\sStreet|\\sAvenue|\\sRoad)\\s*\\d{1,4}\\s?[a-z]?\\b(?:,?\\s*\\d{5}\\s+\\p{Lu}[\\p{L}-]+)?)", caseSensitive: true)
    static let englishAddress = make("(?:\\b(?:at|in|on)\\s+)?(?<![\\d.:/-])(\\d{1,5}\\s+(?!(?i:\(monthNames))\\b)(?:\\p{Lu}[\\p{L}.'-]*\\s){1,3}(?:Street|St|Avenue|Ave|Road|Rd|Square|Lane|Boulevard|Blvd)\\b\\.?)", caseSensitive: true)
    /// Straße oder Platz ohne Hausnummer, nur mit Vorwort: „in der Kantstraße“, „am Potsdamer Platz“, „on Main Street“.
    static let street = make("(?:\\b(?:in|an|auf)\\s+(?:der|die|dem|den)|\\b(?:am|im|in))\\s+(?!(?:(?:Heim|Rück|Hin|Um|Schul|Arbeits)weg|Arbeitsplatz)\\b)((?:\\p{Lu}[\\p{L}.-]*[ -]){0,2}\\p{Lu}[\\p{L}-]*(?:straße|strasse|allee|platz|weg|damm|ufer|gasse|chaussee|\\sStraße|\\sAllee|\\sPlatz|\\sWeg|\\sDamm|\\sUfer|\\sRing))\\b|\\b(?:on|at|in)\\s+((?:\\p{Lu}[\\p{L}.'-]*\\s){1,3}(?:Street|Avenue|Road|Square|Lane|Boulevard))\\b", caseSensitive: true)

    // Wiederholung
    static let afterCompletion = make("\\b(?:nach|ab)\\s+(?:der\\s+)?erledigung\\b|\\bafter\\s+completion\\b|\\bnach\\s+dem\\s+letzten\\s+mal\\b")
    static let everyWeekday = make("\\b(?:jede[nrs]?|every)\\s+(?:woche\\s+(?:am\\s+)?)?(\(weekdayNames))s?\\b")
    static let everyInterval = make("\\b(?:alle|every)\\s+(\\d{1,3}|\(numberWords)|other)\\s+(\(units))\\b")
    static let bareInterval = make("\\b(\\d{1,3}|\(numberWords))\\s+(\(units))\\b")
    static let daily = make("\\btäglich\\b|\\bjeden\\s+tag\\b|\\bdaily\\b|\\bevery\\s+day\\b")
    static let weekly = make("\\bwöchentlich\\b|\\bjede\\s+woche\\b|\\bweekly\\b|\\bevery\\s+week\\b")
    static let monthly = make("\\bmonatlich\\b|\\bjeden\\s+monat\\b|\\bmonthly\\b|\\bevery\\s+month\\b")
    static let yearly = make("\\bjährlich\\b|\\bjedes\\s+jahr\\b|\\byearly\\b|\\bannually\\b|\\bevery\\s+year\\b")
    static let quarterly = make("\\bvierteljährlich\\b|\\bquarterly\\b")
    static let halfYearly = make("\\bhalbjährlich\\b|\\bhalf-yearly\\b")

    // Datum
    static let isoDate = make("\(lead)\\b(\\d{4})-(\\d{2})-(\\d{2})\\b")
    static let numericDate = make("\(lead)(?<![\\d.,])(\\d{1,2})\\.\\s?(\\d{1,2})\\.(?:\\s?(\\d{4}|\\d{2})(?![\\d:.]|\\s?uhr))?")
    static let numericDateWithLead = make("\\b(?:am|bis|ab|vom|zum|den)\\s+(\\d{1,2})\\.(\\d{1,2})\\b(?![.:\\d]|\\s?uhr)")
    static let slashDate = make("\(lead)(?<![\\d/])(\\d{1,2})/(\\d{1,2})/(\\d{4}|\\d{2})\\b")
    static let dayMonthName = make("\(lead)(?<!\\d)(\\d{1,2})(?:\\.|st|nd|rd|th)?\\s*(?:of\\s+)?(\(monthNames))\\b\\.?(?:,?\\s+(\\d{4})\\b)?")
    static let monthNameDay = make("\(lead)\\b(\(monthNames))\\b\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?\\b(?!\\s?(?::|uhr))(?:,?\\s+(\\d{4})\\b)?")
    static let dayAfterTomorrow = make("\\b(?:bis\\s+)?übermorgen\\b|\\b(?:the\\s+)?day\\s+after\\s+tomorrow\\b")
    static let tomorrow = make("(?<!\\bguten\\s)(?<!\\bam\\s)(?<!\\bjeden\\s)(?<!\\bheute\\s)\\b(?:bis\\s+)?morgen\\b|\\b(?:by\\s+|until\\s+)?tomorrow\\b")
    static let today = make("\\b(?:bis\\s+)?heute\\b|\\btoday\\b|\\btonight\\b")
    static let inDays = make("\\bin\\s+(\\d{1,3}|\(numberWords))\\s+(\(units))\\b")
    static let nextWeekWeekday = make("\\b(?:nächste|kommende)\\s+woche\\s+(?:am\\s+)?(\(weekdayNames))\\b|\\b(\(weekdayNames))\\s+(?:nächste\\s+woche|next\\s+week)\\b")
    static let weekday = make("(?:\\b(?:am|bis|ab|nächsten|nächste|kommenden|diesen|on|next|this|by|until)\\s+){0,2}\\b(\(weekdayNames))\\b")
    static let nextWeek = make("\\b(?:nächste|kommende)\\s+woche\\b|\\bnext\\s+week\\b")
    static let weekend = make("\\bam\\s+wochenende\\b|\\bthis\\s+weekend\\b|\\bon\\s+the\\s+weekend\\b")

    // Uhrzeit
    static let timeRange = make("(?:\\b(?:von|um|ab|from|at)\\s+)?(?<![\\d.:])(\\d{1,2})[:.](\\d{2})\\s*(?:uhr)?\\s*(?:-|–|—|\\bbis\\b|\\bto\\b|\\buntil\\b)\\s*(\\d{1,2})[:.](\\d{2})(?![\\d.])\\s*(?:uhr\\b|h\\b)?")
    static let hourRange = make("(?:\\b(?:von|um|ab)\\s+)?(?<![\\d.:])(\\d{1,2})\\s*(?:uhr\\s*)?(?:-|–|—|\\bbis\\b)\\s*(\\d{1,2})\\s*uhr\\b")
    static let amPm = make("(?:\\b(?:at|by|from)\\s+)?(?<![\\d.:])(\\d{1,2})(?::(\\d{2}))?\\s?(am|pm|a\\.m\\.|p\\.m\\.)(?![\\p{L}])(?!\\s+(?:\(weekdayNames)|\\d))")
    static let halfPast = make("(?:\\bum\\s+)?\\bhalb\\s+(\\d{1,2}|\(numberWords))\\b(?:\\s*uhr\\b)?")
    static let colonTime = make("(?:\\b(?:um|ab|gegen|bis|at|by|from)\\s+)?(?<![\\d.:])(\\d{1,2}):(\\d{2})(?!\\d)\\s*(?:uhr\\b|h\\b)?")
    static let dotTime = make("(?:\\b(?:um|ab|gegen|bis)\\s+)?(?<![\\d.:])(\\d{1,2})\\.(\\d{2})\\s*uhr\\b")
    static let oClock = make("(?:\\b(?:um|ab|gegen|bis)\\s+)?(?<![\\d.:])(\\d{1,2})\\s*uhr\\b(?:\\s*(\\d{2})\\b)?")
    static let atHour = make("\\b(?:um|at)\\s+(\\d{1,2})\\b(?![.:]?\\d|\\.\\s?\\d|\\s*(?:%|€|\(units)|\(monthNames)))()")
    static let inMinutes = make("\\bin\\s+(\\d{1,3}|\(numberWords))\\s+(minuten?|min\\.?|minutes?|stunden?|std\\.?|hours?)(?![\\p{L}])")
    static let dayPart = make("(?:\\b(?:am|in\\s+the|at)\\s+)?\\b(früh|morgens?|vormittags?|nachmittags?|mittags?|abends?|nachts?|morning|afternoon|noon|evening|night)\\b")
    static let dayPartAdverb = make("\\b(morgens|vormittags|nachmittags|mittags|abends)\\b|\\b(?:in\\s+the\\s+)(morning|afternoon|evening)\\b")

    // Titel
    static let dictationLead = make("^(?:(?:bitte\\s+)?erinner(?:e|\\s+sie)?\\s+mich(?:\\s+bitte)?(?:\\s*,?\\s*daran)?\\s*[,:]?\\s*(?:dass\\s+ich\\s+|dass\\s+|an\\s+(?:den\\s+|die\\s+|das\\s+)?|zu\\s+)?|(?:please\\s+)?remind\\s+me\\s+(?:to\\s+|about\\s+|of\\s+)?|(?:neue[rs]?\\s+(?:aufgabe|eintrag|termin|erinnerung)|new\\s+(?:task|entry|event|reminder)|todo|to-do|termin|aufgabe|notiz)\\s*:\\s*|ich\\s+muss\\s+|i\\s+(?:need|have)\\s+to\\s+)")
    static let danglingWord = make("^(?:am|um|bis|ab|von|vom|den|on|at|by|until|from)\\s+(?=\\S)(?=.*$)(?!.*\\b\\d)|\\s+(?:am|um|bis|ab|von|vom|den|der|on|at|by|until|from|the)$|^(?:am|um|bis|ab|von|vom|den|on|at|by)$")
    static let trailingInfinitive = make("(?<=\\S)\\s+zu\\s+(\\p{Ll}[\\p{Ll}]*n)$")
    static let mailPrefix = make("^\\s*(?:aw|wg|re|fwd?|betreff|subject)\\s*:\\s*")
    static let greeting = make("^(?:hallo|hi|hey|liebe[rs]?|sehr\\s+geehrte|guten\\s+(?:tag|morgen|abend)|moin|servus|dear|hello)\\b[^.!?]{0,40}[,!]?$")
    static let eventWord = make("(?:termin|treffen|konzert|geburtstag|urlaub|meeting|besprechung|feier|party|flug|hochzeit|besuch|festival|theater|kino|abendessen|vernissage|ausstellung|vorstellung|birthday|concert|flight|wedding|dinner|appointment|vacation|holiday|show)")
}
