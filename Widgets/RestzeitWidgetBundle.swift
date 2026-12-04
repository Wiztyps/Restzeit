import SwiftUI
import WidgetKit

/// Alle Widgets von Restzeit.
///
/// - Countdown: ein Eintrag (Home: klein/mittel, Sperrbildschirm: rund/rechteckig/Zeile)
/// - Anstehend: Liste der nächsten Termine (Home: klein/mittel/groß, Sperrbildschirm: rechteckig)
/// - Überblick: Anzahl überfälliger und heute fälliger Einträge
@main
struct RestzeitWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWidget()
        UpcomingWidget()
        SummaryWidget()
    }
}
