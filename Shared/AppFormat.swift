import Foundation
import RestzeitCore

/// Einstellungen, die App, Widgets und die Teilen-Funktion gemeinsam lesen.
enum SharedKey {
    static let language = "language"
    static let colorTheme = "colorTheme"
    static let countdownStyle = "countdownStyle"
    /// Versteckter Modus ist eingeschaltet.
    static let hannahActive = "hannahActive"
    /// Farbe des versteckten Modus: `ThemeID.hannahconda` (Pink) oder `.hannahmarine`.
    static let hannahColor = "hannahColor"
    /// Umschalter Privat/Arbeit eingeschaltet und gewählter Bereich.
    static let workspacesEnabled = "workspacesEnabled"
    static let workspace = "workspace"
}

/// Sprache der Oberfläche: iOS-Einstellung oder in der App fest gewählt.
enum LanguageChoice: String, CaseIterable, Identifiable {
    case system, de, en

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L("Wie iPhone", "Same as iPhone")
        case .de: return "Deutsch"
        case .en: return "English"
        }
    }

    static var current: LanguageChoice {
        LanguageChoice(rawValue: AppGroup.defaults.string(forKey: SharedKey.language) ?? "") ?? .system
    }

    var resolved: AppLanguage {
        switch self {
        case .system: return .best(for: Locale.preferredLanguages)
        case .de: return .de
        case .en: return .en
        }
    }

    /// Muss laufen, bevor Texte erzeugt werden (Start der App, Widgets, Erweiterungen, Kurzbefehle).
    static func apply() {
        let language = current.resolved
        if L10n.language != language { L10n.language = language }
    }
}

/// Sprache, Kalender und Datumsformate.
///
/// Die Formate folgen der gewählten Sprache der App. Steht das iPhone auf derselben Sprache,
/// gelten seine regionalen Einstellungen (z. B. 24-Stunden-Anzeige), sonst deutsche bzw. britische.
enum AppFormat {
    static var locale: Locale {
        let current = Locale.autoupdatingCurrent
        let language = L10n.language
        if current.language.languageCode?.identifier == language.rawValue { return current }
        switch language {
        case .de: return Locale(identifier: "de_DE")
        case .en: return Locale(identifier: "en_GB")
        }
    }

    static var calendar: Calendar {
        var calendar = Calendar.autoupdatingCurrent
        calendar.locale = locale
        return calendar
    }

    static var dates: DateText { DateText(calendar: calendar, locale: locale) }

    /// Restzeit-Darstellung aus den gemeinsamen Einstellungen.
    static var countdownStyle: CountdownStyle {
        CountdownStyle(rawValue: AppGroup.defaults.string(forKey: SharedKey.countdownStyle) ?? "") ?? .days
    }

    /// Kurzes Datum für Listen – mit Jahr nur, wenn es nicht im aktuellen Jahr liegt.
    static func listDate(_ date: Date, isAllDay: Bool, now: Date = .now) -> String {
        let text = dates
        let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        // Um den Jahreswechsel sind Termine der nächsten Monate auch ohne Jahr eindeutig.
        let isNear = abs(date.timeIntervalSince(now)) < 180 * 86_400
        let day = sameYear || isNear ? text.short(date) : text.medium(date)
        return isAllDay ? day : "\(day), \(text.time(date))"
    }

    /// „19. Dez.“ – für schmale Spalten.
    static func compactDate(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).day().month(.abbreviated))
    }

    /// „Do. 24.“ – für schmale Spalten in den nächsten Tagen.
    static func weekdayAndDay(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).weekday(.abbreviated).day())
    }

    /// „Do. 14:00“ – wo für Datum und Uhrzeit kein Platz ist, in den nächsten Tagen aber beides gemeint sein muss.
    static func weekdayAndTime(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).weekday(.abbreviated).hour().minute())
    }

    /// „Dienstag, 22. Dezember“, in einem anderen Jahr mit Jahreszahl.
    static func fullDay(_ date: Date, now: Date = .now) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: calendar).weekday(.wide).day().month(.wide)
        return date.formatted(calendar.isDate(date, equalTo: now, toGranularity: .year) ? style : style.year())
    }

    /// „21. Juni 2027“
    static func longDate(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).day().month(.wide).year())
    }

    /// „Dezember 2026“
    static func monthTitle(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).month(.wide).year())
    }

    static func number(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }

    /// Deep Link zu einem Eintrag.
    static func url(for itemID: UUID) -> URL {
        URL(string: "restzeit://item/\(itemID.uuidString)")!
    }
}
