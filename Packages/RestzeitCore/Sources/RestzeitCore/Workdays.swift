import Foundation

/// Gesetzliche Feiertage, die beim Zählen von Arbeitstagen wegfallen. Die Kennungen werden gespeichert.
public enum HolidayRegion: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Nur Wochenenden fallen weg. Heißt nicht `none`, damit es sich nicht mit „kein Wert“ verwechseln lässt.
    case weekendsOnly = "none"
    /// Die neun Feiertage, die überall in Deutschland gelten.
    case germany = "de"
    case badenWuerttemberg = "de-BW", bavaria = "de-BY", berlin = "de-BE", brandenburg = "de-BB", bremen = "de-HB",
         hamburg = "de-HH", hesse = "de-HE", mecklenburg = "de-MV", lowerSaxony = "de-NI", northRhine = "de-NW",
         rhineland = "de-RP", saarland = "de-SL", saxony = "de-SN", saxonyAnhalt = "de-ST", schleswig = "de-SH", thuringia = "de-TH"
    case austria = "at"

    public var id: String { rawValue }

    /// Die 16 Bundesländer, alphabetisch.
    public static let states: [HolidayRegion] = [
        .badenWuerttemberg, .bavaria, .berlin, .brandenburg, .bremen, .hamburg, .hesse, .mecklenburg, .lowerSaxony,
        .northRhine, .rhineland, .saarland, .saxony, .saxonyAnhalt, .schleswig, .thuringia
    ]

    /// Vorgabe nach der Region des iPhones.
    public static func suggested(forRegion code: String?) -> HolidayRegion {
        switch code?.uppercased() {
        case "DE": return .germany
        case "AT": return .austria
        default: return .weekendsOnly
        }
    }

    public var title: String {
        switch self {
        case .weekendsOnly: return L("Keine", "None")
        case .germany: return L("Deutschland, bundesweit", "Germany, nationwide")
        case .badenWuerttemberg: return "Baden-Württemberg"
        case .bavaria: return L("Bayern", "Bavaria")
        case .berlin: return "Berlin"
        case .brandenburg: return "Brandenburg"
        case .bremen: return "Bremen"
        case .hamburg: return "Hamburg"
        case .hesse: return L("Hessen", "Hesse")
        case .mecklenburg: return L("Mecklenburg-Vorpommern", "Mecklenburg-Western Pomerania")
        case .lowerSaxony: return L("Niedersachsen", "Lower Saxony")
        case .northRhine: return L("Nordrhein-Westfalen", "North Rhine-Westphalia")
        case .rhineland: return L("Rheinland-Pfalz", "Rhineland-Palatinate")
        case .saarland: return "Saarland"
        case .saxony: return L("Sachsen", "Saxony")
        case .saxonyAnhalt: return L("Sachsen-Anhalt", "Saxony-Anhalt")
        case .schleswig: return "Schleswig-Holstein"
        case .thuringia: return L("Thüringen", "Thuringia")
        case .austria: return L("Österreich", "Austria")
        }
    }

    /// Feiertage eines Jahres als fortlaufende Tageszahl. Was nur in einzelnen Gemeinden gilt (Mariä Himmelfahrt in
    /// Teilen Bayerns, Fronleichnam in Teilen von Sachsen und Thüringen), zählt hier als Arbeitstag.
    func holidays(in year: Int) -> Set<Int> {
        guard self != .weekendsOnly else { return [] }
        let easter = DayNumber.easter(in: year)
        func on(_ month: Int, _ day: Int) -> Int { DayNumber.of(year: year, month: month, day: day) }

        if self == .austria {
            return [on(1, 1), on(1, 6), easter + 1, on(5, 1), easter + 39, easter + 50, easter + 60, on(8, 15), on(10, 26),
                    on(11, 1), on(12, 8), on(12, 25), on(12, 26)]
        }

        // Neujahr, Karfreitag, Ostermontag, Tag der Arbeit, Christi Himmelfahrt, Pfingstmontag, Tag der Deutschen Einheit, Weihnachten
        var days: Set<Int> = [on(1, 1), easter - 2, easter + 1, on(5, 1), easter + 39, easter + 50, on(10, 3), on(12, 25), on(12, 26)]
        // Heilige Drei Könige
        if [.badenWuerttemberg, .bavaria, .saxonyAnhalt].contains(self) { days.insert(on(1, 6)) }
        // Internationaler Frauentag
        if [.berlin, .mecklenburg].contains(self) { days.insert(on(3, 8)) }
        // Fronleichnam
        if [.badenWuerttemberg, .bavaria, .hesse, .northRhine, .rhineland, .saarland].contains(self) { days.insert(easter + 60) }
        // Mariä Himmelfahrt
        if self == .saarland { days.insert(on(8, 15)) }
        // Weltkindertag
        if self == .thuringia { days.insert(on(9, 20)) }
        // Reformationstag
        if [.brandenburg, .bremen, .hamburg, .mecklenburg, .lowerSaxony, .saxony, .saxonyAnhalt, .schleswig, .thuringia].contains(self) {
            days.insert(on(10, 31))
        }
        // Allerheiligen
        if [.badenWuerttemberg, .bavaria, .northRhine, .rhineland, .saarland].contains(self) { days.insert(on(11, 1)) }
        // Buß- und Bettag: Mittwoch vor dem 23. November
        if self == .saxony {
            let limit = on(11, 23)
            days.insert(limit - (DayNumber.weekday(of: limit) + 4) % 7 - 1)
        }
        return days
    }
}

/// Zählt Arbeitstage: Montag bis Freitag ohne gesetzliche Feiertage.
public enum Workdays {
    /// Arbeitstage nach dem Tag von `start` bis einschließlich zum Tag von `end`. Heute zählt also nicht mit, der Termin schon.
    public static func count(after start: Date, through end: Date, region: HolidayRegion, calendar: Calendar) -> Int {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let from = gregorian.dateComponents([.year, .month, .day], from: start)
        let to = gregorian.dateComponents([.year, .month, .day], from: end)
        guard let firstYear = from.year, let lastYear = to.year else { return 0 }
        let first = DayNumber.of(year: firstYear, month: from.month ?? 1, day: from.day ?? 1)
        let last = DayNumber.of(year: lastYear, month: to.month ?? 1, day: to.day ?? 1)
        guard last > first else { return 0 }

        let days = last - first
        var count = days / 7 * 5
        for offset in 0..<(days % 7) where !DayNumber.isWeekend(last - offset) { count += 1 }
        for year in firstYear...lastYear {
            count -= region.holidays(in: year).filter { $0 > first && $0 <= last && !DayNumber.isWeekend($0) }.count
        }
        return max(0, count)
    }
}

/// Fortlaufende Tageszahl im gregorianischen Kalender (0 = 1. Januar 1970). Rechnet ohne `Calendar`, damit lange
/// Listen flüssig bleiben.
enum DayNumber {
    static func of(year: Int, month: Int, day: Int) -> Int {
        let shifted = month <= 2 ? year - 1 : year
        let era = (shifted >= 0 ? shifted : shifted - 399) / 400
        let yearOfEra = shifted - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    /// 0 = Montag … 6 = Sonntag. Der 1. Januar 1970 war ein Donnerstag.
    static func weekday(of day: Int) -> Int { ((day + 3) % 7 + 7) % 7 }

    static func isWeekend(_ day: Int) -> Bool { weekday(of: day) >= 5 }

    /// Ostersonntag nach der gregorianischen Osterformel.
    static func easter(in year: Int) -> Int {
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let n = h + l - 7 * m + 114
        return of(year: year, month: n / 31, day: n % 31 + 1)
    }
}
