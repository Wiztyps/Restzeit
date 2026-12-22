import Foundation

/// Name der App in allen Texten. Für Home-Bildschirm und iOS-Einstellungen steht er noch einmal als
/// `RZ_APP_NAME` in `Config/Restzeit.xcconfig`; mehr Stellen gibt es nicht.
///
/// Projekt, Bundle-IDs, App Group und iCloud-Container heißen weiter „Restzeit“. Sie sind unsichtbar, und mit
/// neuen Kennungen verlöre jeder seine Daten.
public enum AppName {
    public static let current = "Taskpilot"

    /// Auch frühere Namen. So findet die App ihren Kalender und ihre Sicherungen nach einer Umbenennung wieder.
    public static let all = [current, "Takt", "Restzeit"]
}
