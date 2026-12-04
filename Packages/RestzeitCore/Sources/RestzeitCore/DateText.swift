import Foundation

/// Datumsformate, die unabhängig von der UI gebraucht werden (Mitteilungen, Export).
public struct DateText: Sendable {
    public var calendar: Calendar
    public var locale: Locale

    public init(calendar: Calendar, locale: Locale) {
        self.calendar = calendar
        self.locale = locale
    }

    private var base: Date.FormatStyle {
        Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }

    /// „Fr., 15. Dez.“
    public func short(_ date: Date) -> String {
        date.formatted(base.weekday(.abbreviated).day().month(.abbreviated))
    }

    /// „Fr., 15. Dez. 2026“
    public func medium(_ date: Date) -> String {
        date.formatted(base.weekday(.abbreviated).day().month(.abbreviated).year())
    }

    /// „14:30“
    public func time(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone))
    }

    /// „15.12.2026“
    public func numeric(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%02d.%02d.%04d", c.day ?? 0, c.month ?? 0, c.year ?? 0)
    }

    /// „14:30“ ohne Locale-Abhängigkeit (für CSV).
    public func numericTime(_ date: Date) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// Termin inkl. Uhrzeit, sofern nicht ganztägig.
    public func dueText(_ date: Date, isAllDay: Bool) -> String {
        isAllDay ? medium(date) : "\(medium(date)), \(time(date))"
    }
}
