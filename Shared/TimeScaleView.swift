import RestzeitCore
import SwiftUI

/// Zeitskala: ein Strich je Stunde, Tag, Woche oder Monat, rechts der Termin. Was vergangen ist, verblasst,
/// der angebrochene Abschnitt trägt auf Wunsch die Signalfarbe.
struct TimeScaleView: View {
    let scale: TimeScale
    let color: Color
    var current: Color?

    var body: some View {
        Canvas { context, size in
            Self.draw(scale, in: &context, size: size, color: color, current: current ?? color)
        }
        .accessibilityHidden(true)
    }

    private static func draw(_ scale: TimeScale, in context: inout GraphicsContext, size: CGSize, color: Color, current: Color) {
        guard scale.count > 0, size.width > 0 else { return }
        let width = min(2, max(1, size.width / CGFloat(scale.count) * 0.45))
        // Der erste Strich steht ganz links, der Termin ganz rechts.
        let step = scale.count > 1 ? (size.width - width) / CGFloat(scale.count - 1) : 0
        for index in 0..<scale.count {
            let fromDue = scale.count - 1 - index
            let height = scale.isMajor(fromDue) ? size.height : size.height * 0.62
            let bar = Path(
                roundedRect: CGRect(x: CGFloat(index) * step, y: size.height - height, width: width, height: height),
                cornerRadius: width / 2
            )
            if fromDue >= scale.remaining {
                context.fill(bar, with: .color(color.opacity(0.26)))
            } else {
                context.fill(bar, with: .color(fromDue == scale.remaining - 1 ? current : color))
            }
        }
    }
}
