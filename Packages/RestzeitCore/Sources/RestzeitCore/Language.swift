import Foundation

/// Sprachen der Oberfläche.
public enum AppLanguage: String, Codable, CaseIterable, Sendable, Identifiable {
    case de
    case en

    public var id: String { rawValue }

    /// Passende Sprache zu den iOS-Spracheinstellungen (erste unterstützte, sonst Deutsch).
    public static func best(for preferredLanguages: [String]) -> AppLanguage {
        for identifier in preferredLanguages {
            let code = identifier.lowercased().prefix(2)
            if let match = AppLanguage(rawValue: String(code)) { return match }
        }
        return .de
    }
}

/// Aktive Sprache. App, Widgets und Erweiterungen setzen sie beim Start und nach einem Wechsel
/// in den Einstellungen; danach liefern alle Texte sofort die neue Sprache (ohne Neustart).
public enum L10n {
    public static var language: AppLanguage = .de
}

/// Text in der aktiven Sprache: links Deutsch, rechts Englisch.
///
/// Beide Fassungen stehen bewusst nebeneinander im Code. So fällt eine fehlende Übersetzung
/// schon beim Bauen auf und nicht erst auf dem iPhone.
public func L(_ de: @autoclosure () -> String, _ en: @autoclosure () -> String) -> String {
    switch L10n.language {
    case .de: return de()
    case .en: return en()
    }
}
