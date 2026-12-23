import ActivityKit
import Foundation

/// Daten des Countdowns auf dem Sperrbildschirm (Live-Aktivität). Die App startet ihn, die Widgets zeichnen ihn.
struct CountdownAttributes: ActivityAttributes {
    /// Was sich ändern kann, während er läuft.
    struct ContentState: Codable, Hashable {
        var title: String
        var place: String
        var symbolName: String
        var isTask: Bool
    }

    var itemID: UUID
    var start: Date
    var due: Date
}
