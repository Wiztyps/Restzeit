import RestzeitCore
import SwiftUI

/// Vorschau eines App-Symbols, wie iOS es gerade hell oder dunkel zeigt.
struct AppIconPreview: View {
    @AppStorage(SharedKey.hannahColor, store: AppGroup.defaults) private var hannahColor = ThemeID.hannahconda.rawValue
    let design: AppIconDesign
    let size: CGFloat

    var body: some View {
        switch design {
        case .treppe: LogoView(size: size)
        case .uhr: ClockLogo(size: size)
        case .schlange:
            Image(hannahColor == ThemeID.hannahmarine.rawValue ? "LogoSchlangeMarine" : "LogoSchlange")
                .resizable()
                .frame(width: size, height: size)
                .clipShape(iconShape(size))
                .accessibilityHidden(true)
        }
    }
}

private func iconShape(_ size: CGFloat) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous)
}

/// Hintergrund: Leitfarbe des Themas, dunkel das Grau, das iOS dunklen Symbolen unterlegt.
private struct IconBackground: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LinearGradient(
            colors: colorScheme == .dark ? [Color(rgb: 0x313133), Color(rgb: 0x141415)] : [theme.main2, theme.main],
            startPoint: .top, endPoint: .bottom
        )
    }
}

/// Die Treppe als bewegliches Bild: Eine Kugel hüpft Stufe um Stufe nach unten.
///
/// Zeichnet dieselbe Form wie das App-Symbol, in den Farben des gewählten Themas.
struct LogoView: View {
    /// Siehe `StairScene`.
    var position: Double = 1
    var size: CGFloat = 112

    var body: some View {
        ZStack {
            IconBackground()
            StairScene(position: position)
        }
        .frame(width: size, height: size)
        .clipShape(iconShape(size))
        .accessibilityHidden(true)
    }
}

/// Treppe und Kugel ohne Hintergrund. Ist die Fläche breiter als hoch, läuft die unterste Stufe nach rechts weiter.
struct StairScene: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    /// Lage der Kugel: 0 = oberste Stufe, 1 = wie im App-Symbol, 4 = aus dem Bild gehüpft.
    /// Zwischenwerte liegen auf dem Bogen von einer Stufe zur nächsten.
    var position: Double

    var body: some View {
        GeometryReader { proxy in
            scene(scale: proxy.size.height / 1024)
        }
    }

    private func scene(scale: CGFloat) -> some View {
        let isDark = colorScheme == .dark
        return ZStack(alignment: .topLeading) {
            StairShape()
                .fill(isDark ? theme.accent : .white)
            StairShape()
                .fill(LinearGradient(
                    colors: isDark ? [.clear, .black.opacity(0.22)] : [.clear, theme.main.opacity(0.3)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
            Circle()
                .fill(theme.signal)
                .overlay {
                    // Licht von links oben
                    Circle().fill(RadialGradient(
                        colors: [.white.opacity(0.32), .white.opacity(0), .black.opacity(0.13)],
                        center: UnitPoint(x: 0.33, y: 0.27), startRadius: 0, endRadius: StairMetrics.radius * 1.7 * scale
                    ))
                }
                .frame(width: StairMetrics.radius * 2 * scale, height: StairMetrics.radius * 2 * scale)
                .modifier(HopEffect(position: position, scale: scale))
        }
    }
}

/// Die Uhr: Ihre Zeiger bilden ein Häkchen, der farbige Bogen am Rand ist die Restzeit.
struct ClockLogo: View {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    var size: CGFloat = 112

    var body: some View {
        let isDark = colorScheme == .dark
        let face = isDark ? theme.main.opacity(0.55) : Color.white
        let ring = isDark ? theme.main : theme.main.opacity(0.24)
        let hands = isDark ? theme.accent : theme.main
        ZStack {
            IconBackground()
            Canvas { context, canvas in
                var context = context
                context.scaleBy(x: canvas.width / 1024, y: canvas.height / 1024)
                func point(_ degrees: Double, _ radius: Double, from center: CGPoint = CGPoint(x: 512, y: 512)) -> CGPoint {
                    let angle = degrees * .pi / 180
                    return CGPoint(x: center.x + radius * sin(angle), y: center.y - radius * cos(angle))
                }
                context.fill(Path(ellipseIn: CGRect(x: 156, y: 156, width: 712, height: 712)), with: .color(face))
                let band = StrokeStyle(lineWidth: 52)
                context.stroke(Path(ellipseIn: CGRect(x: 182, y: 182, width: 660, height: 660)), with: .color(ring), style: band)
                var arc = Path()
                arc.addArc(center: CGPoint(x: 512, y: 512), radius: 330, startAngle: .degrees(-148), endAngle: .degrees(-48), clockwise: false)
                context.stroke(arc, with: .color(theme.signal), style: band)
                for degrees in [90.0, 180, 270] {
                    var tick = Path()
                    tick.move(to: point(degrees, 260))
                    tick.addLine(to: point(degrees, 224))
                    context.stroke(tick, with: .color(ring), style: StrokeStyle(lineWidth: 24, lineCap: .round))
                }
                let pivot = CGPoint(x: 494, y: 584)
                var check = Path()
                check.move(to: point(-53, 172, from: pivot))
                check.addLine(to: pivot)
                check.addLine(to: point(40, 296, from: pivot))
                context.stroke(check, with: .color(hands), style: StrokeStyle(lineWidth: 88, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
        .clipShape(iconShape(size))
        .accessibilityHidden(true)
    }
}

/// Maße des Symbols, bezogen auf eine Kantenlänge von 1024.
private enum StairMetrics {
    static let edges: [CGFloat] = [0, 232, 506, 780, 1024]
    static let tops: [CGFloat] = [322, 496, 670, 844]
    static let radius: CGFloat = 124

    /// Mittelpunkt der Kugel auf einer Stufe. Die letzte Lage liegt rechts außerhalb.
    static func rest(_ step: Int) -> CGPoint {
        let index = min(max(step, 0), 4)
        if index == 4 { return CGPoint(x: 1190, y: tops[3] - radius) }
        let x = index == 1 ? 372 : (edges[index] + edges[index + 1]) / 2
        return CGPoint(x: x, y: tops[index] - radius)
    }
}

private struct StairShape: Shape {
    func path(in rect: CGRect) -> Path {
        guard rect.height > 0 else { return Path() }
        let scale = rect.height / 1024, right = rect.width / scale
        let corner: CGFloat = 24
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 1024))
        path.addLine(to: CGPoint(x: 0, y: StairMetrics.tops[0]))
        for index in 1..<4 {
            let x = StairMetrics.edges[index], top = StairMetrics.tops[index - 1]
            path.addLine(to: CGPoint(x: x - corner, y: top))
            path.addQuadCurve(to: CGPoint(x: x, y: top + corner), control: CGPoint(x: x, y: top))
            path.addLine(to: CGPoint(x: x, y: StairMetrics.tops[index]))
        }
        path.addLine(to: CGPoint(x: right, y: StairMetrics.tops[3]))
        path.addLine(to: CGPoint(x: right, y: 1024))
        path.closeSubpath()
        return path.applying(CGAffineTransform(scaleX: scale, y: scale))
    }
}

/// Bewegt die Kugel. SwiftUI rechnet beim Animieren jede Zwischenlage aus, dadurch hüpft sie im Bogen.
private struct HopEffect: GeometryEffect {
    var position: Double
    let scale: CGFloat

    var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let center = center(at: position)
        return ProjectionTransform(CGAffineTransform(
            translationX: (center.x - StairMetrics.radius) * scale,
            y: (center.y - StairMetrics.radius) * scale
        ))
    }

    private func center(at position: Double) -> CGPoint {
        let limited = min(max(position, 0), 4)
        let step = Int(limited)
        let share = CGFloat(limited - Double(step))
        let from = StairMetrics.rest(step)
        guard share > 0 else { return from }
        let to = StairMetrics.rest(step + 1)
        // Erst ein kleiner Satz nach oben, dann der Fall auf die nächste Stufe.
        let lift = 480 * share * (1 - share) * (1 - share * 0.4)
        return CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share * share - lift)
    }
}
