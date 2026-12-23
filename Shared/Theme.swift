import RestzeitCore
import SwiftUI
import UIKit

extension Color {
    /// Farbe aus „#RRGGBB“.
    init(hex: String) {
        self.init(rgb: ColorPalette.value(of: hex))
    }

    init(rgb: UInt32) {
        self.init(
            .sRGB,
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            opacity: 1
        )
    }

    /// Wechselt mit hell und dunkel.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// Listenfarbe: in dunkler Umgebung aufgehellt, damit Kreise und Symbole gut lesbar bleiben.
    static func list(_ hex: String) -> Color {
        let value = ColorPalette.value(of: hex)
        return Color(light: value, dark: ColorPalette.lightened(value))
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum ColorPalette {
    /// Farbe für alles ohne eigene Farbe: die Leitfarbe des gewählten Themas.
    static var brandHex: String { AppTheme.selected.id.mainHex }

    /// Auswahl für Listen und Einträge: gleiche Kraft, nebeneinander gut unterscheidbar.
    static let hexValues: [String] = [
        "#C2305E", "#D4572A", "#B4690E", "#1F8A5B", "#0F8787", "#2A7AB8", "#7A4FC3", "#5F6875"
    ]

    /// Vorgabe für neue Listen.
    static let listHex = "#2A7AB8"

    static func value(of hex: String) -> UInt32 {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return ThemeID.standard.shades.light.main }
        return value
    }

    /// Mischt dunkle Farben mit Weiß; ohnehin helle Farben bleiben unverändert.
    static func lightened(_ value: UInt32) -> UInt32 {
        let red = Double((value >> 16) & 0xFF), green = Double((value >> 8) & 0xFF), blue = Double(value & 0xFF)
        let brightness = (0.299 * red + 0.587 * green + 0.114 * blue) / 255
        let share: Double = brightness < 0.45 ? 0.45 : (brightness < 0.6 ? 0.28 : 0)
        func mix(_ channel: Double) -> UInt32 { UInt32((channel + (255 - channel) * share).rounded()) }
        return mix(red) << 16 | mix(green) << 8 | mix(blue)
    }
}

// MARK: - Themen

/// Farbthemen der App. Die Kennungen werden gespeichert und dürfen sich nicht ändern.
enum ThemeID: String, CaseIterable, Identifiable, Sendable {
    case marine, tanne, pflaume, graphit
    /// Eigene Farben für den Bereich „Arbeit“. Der Aufbau bleibt derselbe, damit beim Umschalten nichts springt.
    case arbeit
    /// Versteckter Spielmodus in Pink und in Marine.
    case hannahconda, hannahmarine

    var id: String { rawValue }

    /// Farbthema beim ersten Start. Dazu passen `AppIcon`, `AccentColor` und `LaunchBackground` in den Assets.
    static let standard: ThemeID = .marine

    /// Auswahl in den Einstellungen.
    static let selectable: [ThemeID] = [.marine, .tanne, .pflaume, .graphit]

    /// Auswahl im Spielmodus.
    static let playful: [ThemeID] = [.hannahconda, .hannahmarine]

    /// Leitfarbe als „#RRGGBB“.
    var mainHex: String { String(format: "#%06X", shades.light.main) }

    var name: String {
        switch self {
        case .marine: return L("Marine", "Navy")
        case .tanne: return L("Tanne", "Fir")
        case .pflaume: return L("Pflaume", "Plum")
        case .graphit: return L("Graphit", "Graphite")
        case .arbeit: return L("Arbeit", "Work")
        case .hannahconda: return L("Pink", "Pink")
        case .hannahmarine: return L("Marine", "Navy")
        }
    }
}

/// Alles, was am versteckten Modus einen Namen hat, steht hier an einer Stelle.
enum HannahInfo {
    static let name = "\(shortName) \(suffix)"
    static let shortName = "Hannahconda"
    static let suffix = "Beta"
}

/// Grundaufbau der Oberfläche.
enum LayoutKind: Sendable {
    case standard, playful
}

/// Farben, Rundungen und Schriftschnitt der Oberfläche.
struct AppTheme: Equatable, Hashable {
    let id: ThemeID

    let page: Color
    let card: Color
    /// Hervorgehobenes Feld in Umschaltern.
    let raised: Color
    let fill: Color
    let line: Color
    let ink: Color
    let ink2: Color
    /// Farbfläche (Kennzahlen, Widgets) und ihre Schriftfarbe.
    let main: Color
    let onMain: Color
    let main2: Color
    /// Farbe für Bedienelemente.
    let accent: Color
    let onAccent: Color
    let soft: Color
    /// Signalfarbe auf der Farbfläche: Überfälliges und der gerade laufende Abschnitt.
    let signal: Color
    let over: Color
    let good: Color

    private init(id: ThemeID) {
        self.id = id
        let shades = id.shades
        func color(_ path: KeyPath<ThemeShades, UInt32>) -> Color {
            Color(light: shades.light[keyPath: path], dark: shades.dark[keyPath: path])
        }
        page = color(\.page)
        card = color(\.card)
        raised = color(\.raised)
        fill = color(\.fill)
        line = color(\.line)
        ink = color(\.ink)
        ink2 = color(\.ink2)
        main = color(\.main)
        onMain = color(\.onMain)
        main2 = color(\.main2)
        accent = color(\.accent)
        onAccent = color(\.onAccent)
        soft = color(\.soft)
        signal = color(\.signal)
        over = color(\.over)
        good = color(\.good)
    }

    static func == (lhs: AppTheme, rhs: AppTheme) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    private static let all: [ThemeID: AppTheme] = Dictionary(uniqueKeysWithValues: ThemeID.allCases.map { ($0, AppTheme(id: $0)) })

    static func theme(_ id: ThemeID) -> AppTheme { all[id] ?? AppTheme(id: id) }

    static func theme(raw: String?) -> AppTheme {
        theme(raw.flatMap(ThemeID.init(rawValue:)) ?? .standard)
    }

    /// Aktuelles Aussehen: der Spielmodus, falls eingeschaltet, sonst das gewählte Farbthema.
    static var selected: AppTheme {
        let defaults = AppGroup.defaults
        if defaults.bool(forKey: SharedKey.hannahActive) { return playful(raw: defaults.string(forKey: SharedKey.hannahColor)) }
        return theme(raw: defaults.string(forKey: SharedKey.colorTheme))
    }

    /// Farbe des Spielmodus, ohne Auswahl Pink.
    static func playful(raw: String?) -> AppTheme {
        theme(raw == ThemeID.hannahmarine.rawValue ? .hannahmarine : .hannahconda)
    }

    var layout: LayoutKind { ThemeID.playful.contains(id) ? .playful : .standard }

    var cardRadius: CGFloat { layout == .playful ? 24 : 14 }

    /// Eigene Karten in einer Spalte mit den Listenkarten von iOS. Deren Rundung gibt iOS vor, seit 26 ist sie größer.
    var listRadius: CGFloat {
        if #available(iOS 26, *) { return 26 }
        return cardRadius
    }

    /// Schaltflächen, Felder, Symbole.
    var controlRadius: CGFloat { layout == .playful ? 20 : 11 }

    /// Erledigter Teil der Schlange. Deckend, damit sich überlappende Stücke nicht abzeichnen.
    var faded: Color {
        id == .hannahmarine ? Color(light: 0xB3C7E3, dark: 0x2A3C57) : Color(light: 0xF7B5CF, dark: 0x6E2A52)
    }

    /// Pupille der Schlange.
    var pupil: Color { Color(rgb: id == .hannahmarine ? 0x0F1B2D : 0x3B0F27) }

    var fontDesign: Font.Design { layout == .playful ? .rounded : .default }

    /// Signalfarbe eines Zustands. Bewusst sparsam: nur Überfälliges und Heutiges bekommt Farbe.
    func tint(_ state: DueState) -> Color {
        switch state {
        case .overdue: return over
        case .today: return accent
        case .upcoming: return ink
        case .past, .unscheduled: return ink2
        case .completed: return good
        }
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AppTheme.theme(.standard)
}

extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Symbole

/// Kuratierte SF Symbols für Einträge und Listen.
enum SymbolCatalog {
    static let symbols: [String] = [
        "calendar", "clock.fill", "alarm.fill", "timer", "checklist", "star.fill",
        "gift.fill", "birthday.cake.fill", "party.popper.fill", "heart.fill", "person.2.fill", "figure.2.and.child.holdinghands",
        "airplane", "beach.umbrella.fill", "tent.fill", "car.fill", "fuelpump.fill", "bicycle",
        "house.fill", "wrench.and.screwdriver.fill", "hammer.fill", "drop.fill", "flame.fill", "smoke.fill",
        "leaf.fill", "pawprint.fill", "cart.fill", "fork.knife", "cup.and.saucer.fill", "wineglass.fill",
        "cross.case.fill", "pills.fill", "stethoscope", "lungs.fill", "dumbbell.fill", "figure.run",
        "eurosign.circle.fill", "creditcard.fill", "banknote.fill", "doc.text.fill", "folder.fill", "briefcase.fill",
        "building.2.fill", "ruler.fill", "shippingbox.fill", "person.crop.rectangle.fill", "signature", "chart.bar.fill",
        "graduationcap.fill", "book.fill", "laptopcomputer", "phone.fill", "envelope.fill", "key.fill",
        "music.note", "gamecontroller.fill", "tv.fill", "camera.fill", "paintbrush.fill", "sparkles",
        "sun.max.fill", "snowflake", "globe.europe.africa.fill", "mappin.and.ellipse", "flag.fill", "bookmark.fill"
    ]

    /// In Version 1.0 ließ sich eine Sanduhr wählen. Einträge und Listen damit bekommen die Uhr.
    static func current(_ name: String) -> String { name.hasPrefix("hourglass") ? "clock.fill" : name }
}

/// Farbe für Schnittstellen, die `CGColor` erwarten (Kalender, PDF).
enum UIColorBridge {
    static func cgColor(hex: String) -> CGColor {
        UIColor(rgb: ColorPalette.value(of: hex)).cgColor
    }
}
