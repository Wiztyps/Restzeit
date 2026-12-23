import AppIntents
import SwiftUI
import WidgetKit

// Tasten für Kontrollzentrum, Sperrbildschirm und Aktionstaste. Ihre Texte zeigt iOS an, sie kommen deshalb aus dem
// String-Katalog und folgen der Sprache des iPhones.

/// Öffnet das Schreibfeld mit der Tastatur.
struct NewEntryControl: ControlWidget {
    static let kind = "NewEntryControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: OpenEntryFieldIntent(.typing)) {
                Label("Neuer Eintrag", systemImage: "square.and.pencil")
            }
        }
        .displayName("Neuer Eintrag")
        .description("Öffnet das Schreibfeld.")
    }
}

/// Öffnet das Schreibfeld und hört sofort zu.
struct DictateEntryControl: ControlWidget {
    static let kind = "DictateEntryControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: OpenEntryFieldIntent(.dictation)) {
                Label("Einsprechen", systemImage: "mic")
            }
        }
        .displayName("Einsprechen")
        .description("Öffnet das Schreibfeld und hört sofort zu.")
    }
}
