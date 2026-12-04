import SwiftUI
import RestzeitCore

extension Color {
    /// Farbe aus „#RRGGBB“.
    init(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        let value = UInt64(text, radix: 16) ?? 0x5E5CE6
        let valid = text.count == 6
        let red = valid ? Double((value >> 16) & 0xFF) / 255 : 0.37
        let green = valid ? Double((value >> 8) & 0xFF) / 255 : 0.36
        let blue = valid ? Double(value & 0xFF) / 255 : 0.90
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }

    /// Markenfarbe der App (Indigo).
    static let brand = Color(hex: ColorPalette.brandHex)
}

enum ColorPalette {
    static let brandHex = "#5E5CE6"

    /// Auswahl für Kategorien und Einträge.
    static let hexValues: [String] = [
        "#FF3B30", "#FF9500", "#FFCC00", "#34C759", "#00C7BE", "#30B0C7",
        "#0A84FF", "#5E5CE6", "#AF52DE", "#FF2D55", "#A2845E", "#8E8E93"
    ]
}

/// Kuratierte SF Symbols für Einträge und Kategorien.
enum SymbolCatalog {
    static let symbols: [String] = [
        "calendar", "hourglass", "alarm.fill", "timer", "checklist", "star.fill",
        "gift.fill", "birthday.cake.fill", "party.popper.fill", "heart.fill", "person.2.fill", "figure.2.and.child.holdinghands",
        "airplane", "beach.umbrella.fill", "tent.fill", "car.fill", "fuelpump.fill", "bicycle",
        "house.fill", "wrench.and.screwdriver.fill", "hammer.fill", "drop.fill", "flame.fill", "smoke.fill",
        "leaf.fill", "pawprint.fill", "cart.fill", "fork.knife", "cup.and.saucer.fill", "wineglass.fill",
        "cross.case.fill", "pills.fill", "stethoscope", "lungs.fill", "dumbbell.fill", "figure.run",
        "eurosign.circle.fill", "creditcard.fill", "banknote.fill", "doc.text.fill", "folder.fill", "briefcase.fill",
        "graduationcap.fill", "book.fill", "laptopcomputer", "phone.fill", "envelope.fill", "key.fill",
        "music.note", "gamecontroller.fill", "tv.fill", "camera.fill", "paintbrush.fill", "sparkles",
        "sun.max.fill", "snowflake", "globe.europe.africa.fill", "mappin.and.ellipse", "flag.fill", "bookmark.fill"
    ]
}

extension DueState {
    /// Signalfarbe des Zustands.
    func tint(dayDelta: Int) -> Color {
        switch self {
        case .overdue: return .red
        case .today: return .orange
        case .upcoming: return dayDelta <= 7 ? .brand : .secondary
        case .past: return .secondary
        case .completed: return .green
        }
    }
}
