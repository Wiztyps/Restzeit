import AppIntents
import Foundation

/// Brücke zu Code, den nur die App kennt. Tasten im Kontrollzentrum gehören zu den Widgets, ihre Aktion führt iOS aber
/// in der App aus. Deshalb muss die Aktion in beiden stehen und ruft hierüber die App auf.
@MainActor
enum AppBridge {
    /// Gesetzt in `AppDelegate`. Im Widget leer.
    static var openEntryField: (@MainActor (_ dictating: Bool) -> Void)?
}

/// Wie das Schreibfeld beginnt.
enum EntryFieldStart: String, AppEnum {
    case typing
    case dictation

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Eingabe"
    static var caseDisplayRepresentations: [EntryFieldStart: DisplayRepresentation] = [
        .typing: "Tippen",
        .dictation: "Einsprechen"
    ]
}

/// Öffnet die App mit dem Schreibfeld. Steht hinter den Tasten für Kontrollzentrum, Sperrbildschirm und Aktionstaste.
struct OpenEntryFieldIntent: OpenIntent {
    static var title: LocalizedStringResource = "Schreibfeld öffnen"
    static var isDiscoverable: Bool = false

    @Parameter(title: "Eingabe")
    var target: EntryFieldStart

    init() {}

    init(_ target: EntryFieldStart) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppBridge.openEntryField?(target == .dictation)
        return .result()
    }
}
