import AppIntents
import Foundation
import RestzeitCore

/// Auswahl im Fokusfilter.
enum SpaceOption: String, AppEnum {
    case personal
    case work

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Bereich"
    static var caseDisplayRepresentations: [SpaceOption: DisplayRepresentation] = [
        .personal: "Privat",
        .work: "Arbeit"
    ]
}

/// Fokusfilter (iPhone-Einstellungen, Fokus, „Filter hinzufügen“): Solange der Fokus an ist, zeigt die App nur Privat
/// oder nur Arbeit. Geht er aus, ruft iOS dieselbe Aktion ohne Auswahl auf.
struct SpaceFocusFilter: SetFocusFilterIntent {
    static var title: LocalizedStringResource = "Privat oder Arbeit"
    static var description = IntentDescription(
        "Zeigt während dieses Fokus nur einen der beiden Bereiche. In der App muss dafür unter Listen „Privat und Arbeit trennen“ eingeschaltet sein."
    )

    @Parameter(title: "Bereich")
    var space: SpaceOption?

    var displayRepresentation: DisplayRepresentation {
        switch space {
        case .personal: return DisplayRepresentation(title: "Nur Privat")
        case .work: return DisplayRepresentation(title: "Nur Arbeit")
        case nil: return DisplayRepresentation(title: "Privat oder Arbeit")
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        FocusSwitch.apply(space)
        return .result()
    }
}

/// Wechselt den Bereich mit dem Fokus und danach zurück (`FocusSpace`).
@MainActor
enum FocusSwitch {
    static func apply(_ option: SpaceOption?) {
        guard AppSettings.workspacesEnabled else { return }
        let defaults = AppSettings.defaults
        func stored(_ key: String) -> Workspace? { defaults.string(forKey: key).flatMap(Workspace.init(rawValue:)) }
        let old = FocusSpace(
            space: AppSettings.workspace, forced: stored(SettingsKey.focusWorkspace), before: stored(SettingsKey.workspaceBeforeFocus)
        )
        let new = old.applying(option.flatMap { Workspace(rawValue: $0.rawValue) })
        guard new != old else { return }
        defaults.set(new.space.rawValue, forKey: SettingsKey.workspace)
        defaults.set(new.forced?.rawValue, forKey: SettingsKey.focusWorkspace)
        defaults.set(new.before?.rawValue, forKey: SettingsKey.workspaceBeforeFocus)
    }

    /// Beim Öffnen: Ein Fokus, der sich änderte, während die App nicht lief, hat sie nicht erreicht.
    static func refresh() async {
        guard AppSettings.workspacesEnabled, let filter = try? await SpaceFocusFilter.current else { return }
        apply(filter.space)
    }
}
