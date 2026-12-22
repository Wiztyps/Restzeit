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
        "#C2305E", "#D4572A", "#B4690E", "#7D7A16", "#1F8A5B", "#0F8787",
        "#2A7AB8", "#4A6FA5", "#5042CE", "#8A4FC3", "#8C5A3C", "#5F6875"
    ]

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
    case marine, indigo, himmel, lagune, tanne, kupfer, pflaume, graphit
    /// Eigene Darstellung für den Bereich „Arbeit“.
    case arbeit
    /// Versteckter Spielmodus.
    case hannahconda

    var id: String { rawValue }

    /// Farbthema beim ersten Start. Dazu passen `AppIcon`, `AccentColor` und `LaunchBackground` in den Assets.
    static let standard: ThemeID = .marine

    /// Auswahl in den Einstellungen.
    static let selectable: [ThemeID] = [.marine, .indigo, .himmel, .lagune, .tanne, .kupfer, .pflaume, .graphit]

    /// Leitfarbe als „#RRGGBB“.
    var mainHex: String { String(format: "#%06X", shades.light.main) }

    var name: String {
        switch self {
        case .indigo: return L("Indigo", "Indigo")
        case .marine: return L("Marine", "Navy")
        case .himmel: return L("Himmel", "Sky")
        case .lagune: return L("Lagune", "Lagoon")
        case .tanne: return L("Tanne", "Fir")
        case .kupfer: return L("Kupfer", "Copper")
        case .pflaume: return L("Pflaume", "Plum")
        case .graphit: return L("Graphit", "Graphite")
        case .arbeit: return L("Arbeit", "Work")
        case .hannahconda: return HannahInfo.name
        }
    }
}

/// Alles, was am versteckten Modus einen Namen hat, steht hier an einer Stelle.
enum HannahInfo {
    static let name = "Hannahconda Beta"
    static let shortName = "Hannahconda"
}

/// Grundaufbau der Oberfläche.
enum LayoutKind: Sendable {
    case standard, work, playful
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
    /// Zweitfarbe: der Sand in der Sanduhr.
    let sand: Color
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
        sand = color(\.sand)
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
        if defaults.bool(forKey: SharedKey.hannahActive) { return theme(.hannahconda) }
        return theme(raw: defaults.string(forKey: SharedKey.colorTheme))
    }

    var layout: LayoutKind {
        switch id {
        case .arbeit: return .work
        case .hannahconda: return .playful
        default: return .standard
        }
    }

    var cardRadius: CGFloat {
        switch layout {
        case .standard: return 14
        case .work: return 6
        case .playful: return 24
        }
    }

    /// Schaltflächen, Felder, Symbole.
    var controlRadius: CGFloat {
        switch layout {
        case .standard: return 11
        case .work: return 5
        case .playful: return 20
        }
    }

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

// MARK: - Sanduhr

/// Die Sanduhr aus dem App-Symbol. `level` ist der Rest im oberen Glas (1 = voll, 0 = abgelaufen).
struct HourglassView: View {
    var level: Double
    var frameColor: Color
    var glassColor: Color
    var sandColor: Color
    var showsStream = true

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 100, size.height / 120)
            var context = context
            context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 120 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            Self.draw(
                in: &context, level: min(1, max(0, level)),
                frame: frameColor, glass: glassColor, sand: sandColor, showsStream: showsStream
            )
        }
        .aspectRatio(100.0 / 120.0, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private static func draw(
        in context: inout GraphicsContext, level: Double, frame: Color, glass: Color, sand: Color, showsStream: Bool
    ) {
        var left = Path()
        left.move(to: CGPoint(x: 27, y: 20))
        left.addCurve(to: CGPoint(x: 46, y: 60), control1: CGPoint(x: 27, y: 40), control2: CGPoint(x: 44, y: 50))
        left.addCurve(to: CGPoint(x: 27, y: 100), control1: CGPoint(x: 44, y: 70), control2: CGPoint(x: 27, y: 80))
        var right = Path()
        right.move(to: CGPoint(x: 73, y: 20))
        right.addCurve(to: CGPoint(x: 54, y: 60), control1: CGPoint(x: 73, y: 40), control2: CGPoint(x: 56, y: 50))
        right.addCurve(to: CGPoint(x: 73, y: 100), control1: CGPoint(x: 56, y: 70), control2: CGPoint(x: 73, y: 80))

        var body = Path()
        body.move(to: CGPoint(x: 27, y: 20))
        body.addCurve(to: CGPoint(x: 46, y: 60), control1: CGPoint(x: 27, y: 40), control2: CGPoint(x: 44, y: 50))
        body.addCurve(to: CGPoint(x: 27, y: 100), control1: CGPoint(x: 44, y: 70), control2: CGPoint(x: 27, y: 80))
        body.addLine(to: CGPoint(x: 73, y: 100))
        body.addCurve(to: CGPoint(x: 54, y: 60), control1: CGPoint(x: 73, y: 80), control2: CGPoint(x: 56, y: 70))
        body.addCurve(to: CGPoint(x: 73, y: 20), control1: CGPoint(x: 56, y: 50), control2: CGPoint(x: 73, y: 40))
        body.closeSubpath()
        context.fill(body, with: .color(glass))

        // Sand liegt im Glas: auf die Form beschnitten, damit er bei jedem Stand sauber abschließt.
        context.drawLayer { layer in
            layer.clip(to: body)
            if level > 0.01 {
                let top = 24 + (1 - level) * 34
                layer.fill(Path(CGRect(x: 20, y: top, width: 60, height: 60 - top)), with: .color(sand))
            }
            let height = 5 + (1 - level) * 25
            var pile = Path()
            pile.move(to: CGPoint(x: 22, y: 101))
            pile.addLine(to: CGPoint(x: 22, y: 101 - height * 0.42))
            pile.addQuadCurve(to: CGPoint(x: 78, y: 101 - height * 0.42), control: CGPoint(x: 50, y: 101 - height * 1.5))
            pile.addLine(to: CGPoint(x: 78, y: 101))
            pile.closeSubpath()
            layer.fill(pile, with: .color(sand))
            if showsStream && level > 0.01 && level < 1 {
                layer.fill(Path(CGRect(x: 49, y: 58, width: 2, height: 40)), with: .color(sand))
            }
        }

        let line = StrokeStyle(lineWidth: 5)
        context.stroke(left, with: .color(frame), style: line)
        context.stroke(right, with: .color(frame), style: line)
        for y in [12.0, 99.0] {
            context.fill(Path(roundedRect: CGRect(x: 17, y: y, width: 66, height: 9), cornerRadius: 3), with: .color(frame))
        }
    }
}

// MARK: - Symbole

/// Kuratierte SF Symbols für Einträge und Listen.
enum SymbolCatalog {
    static let symbols: [String] = [
        "calendar", "hourglass", "alarm.fill", "timer", "checklist", "star.fill",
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
}

/// Farbe für Schnittstellen, die `CGColor` erwarten (Kalender, PDF).
enum UIColorBridge {
    static func cgColor(hex: String) -> CGColor {
        UIColor(rgb: ColorPalette.value(of: hex)).cgColor
    }
}
