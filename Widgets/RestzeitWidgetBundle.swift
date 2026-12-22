import SwiftUI
import WidgetKit

/// Alle Widgets der App.
///
/// - Ablaufende Zeit: Skala bzw. Kalenderblatt mit laufender Uhr (Home: klein/mittel/groß, Sperrbildschirm: rund/rechteckig/Zeile)
/// - Countdown: ein Eintrag (Home: klein/mittel, Sperrbildschirm: rund/rechteckig/Zeile)
/// - Anstehend: Liste der nächsten Einträge (Home: klein/mittel/groß, Sperrbildschirm: rechteckig)
/// - Überblick: Zahlen zu Überfälligem, heute und den nächsten sieben Tagen
@main
struct RestzeitWidgetBundle: WidgetBundle {
    var body: some Widget {
        RunningTimeWidget()
        CountdownWidget()
        UpcomingWidget()
        SummaryWidget()
    }
}
