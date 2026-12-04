import SwiftUI
import UIKit

/// Farben für Diagramme – geprüft auf Farbsehschwächen (Protanopie/Deuteranopie) und Kontrast,
/// jeweils für hellen (#FFFFFF) und dunklen (#1C1C1E) Kartenhintergrund.
///
/// - Serie 1/2 (Blau/Orange): Identität (Aufgaben/Ereignisse); hell ΔE 26,6, dunkel ΔE 27,5.
///   Orange liegt hell bei 2,88:1 – daher gibt es zu jedem Diagramm eine Tabellenansicht.
/// - Status Gut/Warnung (Grün/Gelb): pünktlich/verspätet; ΔE 8,9. Immer mit Symbol und Text.
enum ChartPalette {
    static let series1 = Color(light: "#257DE0", dark: "#338CED")
    static let series2 = Color(light: "#F47230", dark: "#E76624")
    static let statusGood = Color(hex: "#0AAC23")
    static let statusWarning = Color(hex: "#FBB315")
    static let statusCritical = Color(hex: "#DC3C3D")
    static let grid = Color(light: "#E7E7E7", dark: "#303030")
    static let baseline = Color(light: "#C2C2C2", dark: "#474747")
}

extension Color {
    /// Farbe mit eigenem Wert für hellen und dunklen Modus.
    init(light: String, dark: String) {
        let lightColor = UIColor(Color(hex: light))
        let darkColor = UIColor(Color(hex: dark))
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }
}

/// Balkensegment: 4-pt-Rundung nur am Datenende, 1 pt Abstand zum Nachbarsegment
/// (ergibt zusammen die 2-pt-Lücke in Hintergrundfarbe), eckig an der Grundlinie.
struct BarSegmentShape: Shape {
    var roundedTop: Bool
    var gapTop: CGFloat
    var gapBottom: CGFloat

    func path(in rect: CGRect) -> Path {
        let height = max(0, rect.height - gapTop - gapBottom)
        let inner = CGRect(x: rect.minX, y: rect.minY + gapTop, width: rect.width, height: height)
        guard roundedTop else { return Path(inner) }
        let radius = min(4, inner.height / 2, inner.width / 2)
        return UnevenRoundedRectangle(
            cornerRadii: RectangleCornerRadii(topLeading: radius, bottomLeading: 0, bottomTrailing: 0, topTrailing: radius),
            style: .continuous
        )
        .path(in: inner)
    }
}

/// Karte für ein Diagramm mit Titel und Untertitel.
struct ChartCard<Content: View>: View {
    let title: String
    let subtitle: String?
    let content: Content

    init(_ title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Legendeneintrag: Rechteck für Balkenserien, Symbol für Statusserien (nie nur Farbe).
struct ChartLegendItem: View {
    let color: Color
    let label: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption)
                    .foregroundStyle(color)
            } else {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color)
                    .frame(width: 10, height: 10)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Kennzahl-Kachel: Bezeichnung, Wert (proportionale Ziffern), optional Hinweis und Statussymbol.
struct StatTile: View {
    let label: String
    let value: String
    var caption: String?
    var systemImage: String?
    var iconColor: Color = .secondary

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                        .foregroundStyle(iconColor)
                }
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(value)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let caption {
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

enum ChartAxis {
    /// Ganzzahlige, runde Achsenwerte (0 bis knapp über dem Maximum).
    static func integerTicks(maxValue: Int) -> [Int] {
        let top = max(1, maxValue)
        let step = max(1, Int((Double(top) / 4).rounded(.up)))
        let upper = Int((Double(top) / Double(step)).rounded(.up)) * step
        return Array(stride(from: 0, through: upper, by: step))
    }
}
