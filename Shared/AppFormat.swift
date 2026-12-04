import Foundation
import RestzeitCore

/// Sprache, Kalender und Datumsformate der App.
///
/// Die Oberfläche ist auf Deutsch. Damit Datumsangaben dazu passen, wird eine deutsche
/// Locale verwendet, falls das Gerät auf eine andere Sprache eingestellt ist.
enum AppFormat {
    static var locale: Locale {
        let current = Locale.autoupdatingCurrent
        if current.language.languageCode?.identifier == "de" { return current }
        return Locale(identifier: "de_DE")
    }

    static var calendar: Calendar {
        var calendar = Calendar.autoupdatingCurrent
        calendar.locale = locale
        return calendar
    }

    static var dates: DateText { DateText(calendar: calendar, locale: locale) }

    /// Restzeit-Darstellung aus den gemeinsamen Einstellungen.
    static var countdownStyle: CountdownStyle {
        CountdownStyle(rawValue: AppGroup.defaults.string(forKey: "countdownStyle") ?? "") ?? .days
    }

    /// Kurzes Datum für Listen – mit Jahr nur, wenn es nicht im aktuellen Jahr liegt.
    static func listDate(_ date: Date, isAllDay: Bool, now: Date = .now) -> String {
        let text = dates
        let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        let day = sameYear ? text.short(date) : text.medium(date)
        return isAllDay ? day : "\(day), \(text.time(date))"
    }

    /// „Dezember 2026“
    static func monthTitle(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar).month(.wide).year())
    }

    /// Deep Link zu einem Eintrag.
    static func url(for itemID: UUID) -> URL {
        URL(string: "restzeit://item/\(itemID.uuidString)")!
    }
}
