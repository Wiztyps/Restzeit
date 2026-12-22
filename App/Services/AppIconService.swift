import RestzeitCore
import UIKit

/// Auswahl für das App-Symbol. Die Kennungen werden gespeichert und dürfen sich nicht ändern.
///
/// Treppe und Uhr gibt es in jedem Farbthema, die Schlange in den beiden Farben des Spielmodus. Die Bilder liegen als
/// `AppIcon…` in `Assets.xcassets`, das Standardsymbol ist die Treppe in Marine.
enum AppIconDesign: String, CaseIterable, Identifiable {
    case treppe, uhr, schlange

    var id: String { rawValue }

    var title: String {
        switch self {
        case .treppe: return L("Treppe", "Stairs")
        case .uhr: return L("Uhr", "Clock")
        case .schlange: return L("Schlange", "Snake")
        }
    }

    var followsTheme: Bool { self != .schlange }

    /// Name in `Assets.xcassets`, `nil` = Standardsymbol.
    func assetName(theme: ThemeID) -> String? {
        switch self {
        case .schlange: return Self.snakeIsNavy ? "AppIcon-schlange-marine" : "AppIcon-schlange"
        case .treppe where theme == .standard || theme == .hannahmarine: return nil
        case .treppe, .uhr: return "AppIcon-\(rawValue)-\(theme == .hannahmarine ? ThemeID.marine.rawValue : theme.rawValue)"
        }
    }

    /// Die Schlange behält ihre Farbe auch dann, wenn der Spielmodus gerade aus ist.
    static var snakeIsNavy: Bool { AppSettings.defaults.string(forKey: SharedKey.hannahColor) == ThemeID.hannahmarine.rawValue }

    static var current: AppIconDesign {
        AppIconDesign(rawValue: AppSettings.defaults.string(forKey: SettingsKey.iconDesign) ?? "") ?? .treppe
    }
}

/// Wechselt das App-Symbol. iOS meldet jeden Wechsel mit einem Hinweis, deshalb nur, wenn sich wirklich etwas ändert.
@MainActor
enum AppIconService {
    static func apply() {
        let theme: ThemeID = AppSettings.defaults.bool(forKey: SettingsKey.matchIcon) ? AppTheme.selected.id : .standard
        let wanted = AppIconDesign.current.assetName(theme: theme)
        let application = UIApplication.shared
        guard application.supportsAlternateIcons, application.alternateIconName != wanted else { return }
        application.setAlternateIconName(wanted) { error in
            if let error { print("App-Symbol nicht gewechselt: \(error.localizedDescription)") }
        }
    }

    /// Mit dem Spielmodus kommt die Schlange und mit ihm geht sie wieder, außer jemand hat inzwischen selbst gewählt.
    static func hannahChanged(isActive: Bool) {
        let defaults = AppSettings.defaults
        if isActive {
            defaults.set(AppIconDesign.current.rawValue, forKey: SettingsKey.iconBeforeHannah)
            defaults.set(AppIconDesign.schlange.rawValue, forKey: SettingsKey.iconDesign)
        } else if AppIconDesign.current == .schlange, let earlier = defaults.string(forKey: SettingsKey.iconBeforeHannah) {
            defaults.set(earlier, forKey: SettingsKey.iconDesign)
        }
        apply()
    }
}
