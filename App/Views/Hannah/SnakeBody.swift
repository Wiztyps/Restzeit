import SwiftUI

/// Maße der Schlange. Jede Zeile zeichnet ihr eigenes Stück; zwei Zeilen treffen sich genau in der Mitte
/// einer Kehre, wo der Körper senkrecht läuft. Dadurch ist er beliebig lang und lädt trotzdem Zeile für Zeile.
enum SnakeMetrics {
    /// Abstand zum Bildschirmrand: links, rechts und für alles andere auf der Seite gleich.
    static let margin: CGFloat = 16
    static let thickness: CGFloat = 64
    static let pitch: CGFloat = 92
    /// Die Kehre ist ein Halbkreis von einer Zeile zur nächsten.
    static let turn: CGFloat = pitch / 2
    /// Mittelpunkt der Kehren, gemessen vom Rand.
    static let inset: CGFloat = margin + thickness / 2 + turn
    /// Beschriftung: beginnt und endet gleich weit vom Rand, egal in welche Richtung die Zeile läuft.
    static let labelInset: CGFloat = inset - 34
    /// Abstand der Rauten entlang des Körpers.
    static let beadGap: CGFloat = 48
    /// Wie weit der Scheitel des Kopfs über den Körper hinausragt.
    static let crown: CGFloat = 24
    static let headLength: CGFloat = 138
    /// Platz für die Zunge zwischen Kopf und Rand.
    static let tongue: CGFloat = 30
    static let tailHeight: CGFloat = 88
    /// Erledigter Teil.
    static let doneColor = Color(light: 0xF7B5CF, dark: 0x6E2A52)

    /// Rauten am Hals: in gleichem Abstand entlang des Körpers, von der ersten Kehre bis kurz vor das Auge.
    /// Die Raute in der Kehre selbst zeichnet die folgende Zeile.
    static func neckBeads(width: CGFloat, y: CGFloat) -> [CGPoint] {
        let angle = beadGap / turn
        var points = [CGPoint(x: inset - turn * cos(angle), y: y + turn - turn * sin(angle))]
        let last = width - margin - tongue - headLength + 34
        var x = inset + 2 * beadGap - turn * .pi / 2
        while x <= last {
            points.append(CGPoint(x: x, y: y))
            x += beadGap
        }
        return points
    }
}

struct SnakeRow<Content: View>: View {
    @Environment(\.theme) private var theme
    let index: Int
    let isDone: Bool
    @ViewBuilder let content: Content

    var body: some View {
        // Zeile 0 kommt von links aus dem Kopf und läuft nach rechts, die nächste zurück.
        let runsRight = index.isMultiple(of: 2)
        ZStack {
            SnakeSegment(runsRight: runsRight)
                .stroke(isDone ? SnakeMetrics.doneColor : theme.main, lineWidth: SnakeMetrics.thickness)
                .id(runsRight)
                .transition(.opacity)
            content
                .padding(.horizontal, SnakeMetrics.labelInset)
        }
        .frame(height: SnakeMetrics.pitch)
        .overlay(alignment: runsRight ? .topLeading : .topTrailing) {
            // In der Kehre vor dieser Zeile. Spätere Zeilen liegen oben, deshalb wird die Raute nicht verdeckt.
            if !isDone {
                SnakeBead()
                    .padding(.horizontal, SnakeMetrics.margin + SnakeMetrics.thickness / 2 - SnakeBead.size / 2)
                    .offset(y: -SnakeBead.size / 2)
            }
        }
        // Die Schrift wächst mit, aber nur so weit, wie sie in den Körper passt.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .transition(.opacity)
    }
}

/// Mittellinie einer Zeile: halbe Kehre herein, Gerade, halbe Kehre hinaus.
private struct SnakeSegment: Shape {
    let runsRight: Bool

    func path(in rect: CGRect) -> Path {
        let turn = SnakeMetrics.turn
        let left = rect.minX + SnakeMetrics.inset, right = rect.maxX - SnakeMetrics.inset
        let start = runsRight ? left : right, end = runsRight ? right : left
        let entry = runsRight ? start - turn : start + turn, exit = runsRight ? end + turn : end - turn
        var path = Path()
        // Etwas Überstand oben und unten, damit zwischen zwei Zeilen keine Haarlinie bleibt.
        path.move(to: CGPoint(x: entry, y: rect.minY - 0.5))
        path.addLine(to: CGPoint(x: entry, y: rect.minY))
        path.addArc(center: CGPoint(x: start, y: rect.minY), radius: turn,
                    startAngle: .degrees(runsRight ? 180 : 0), endAngle: .degrees(90), clockwise: runsRight)
        path.addArc(center: CGPoint(x: end, y: rect.maxY), radius: turn,
                    startAngle: .degrees(270), endAngle: .degrees(runsRight ? 0 : 180), clockwise: !runsRight)
        path.addLine(to: CGPoint(x: exit, y: rect.maxY + 0.5))
        return path
    }
}

private struct SnakeBead: View {
    @Environment(\.theme) private var theme
    static let size: CGFloat = 18

    var body: some View {
        RoundedRectangle(cornerRadius: 2.5)
            .fill(theme.signal)
            .frame(width: Self.size, height: Self.size)
            .rotationEffect(.degrees(45))
            .accessibilityHidden(true)
    }
}

/// Kopf mit Auge, Lächeln und Zunge, dahinter der Hals bis zur ersten Kehre.
struct SnakeHead: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tongueOut = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let line = SnakeMetrics.crown + SnakeMetrics.thickness / 2
            let end = width - SnakeMetrics.margin - SnakeMetrics.tongue
            let height = SnakeMetrics.thickness + SnakeMetrics.crown
            let eye = CGPoint(x: end - SnakeMetrics.headLength * 0.44, y: height * 0.4)
            ZStack {
                SnakeNeck()
                    .stroke(theme.main, lineWidth: SnakeMetrics.thickness)
                SnakeTongue()
                    .stroke(theme.over, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
                    .offset(x: tongueOut || reduceMotion ? 0 : -14)
                    // Nur die Zunge bewegt sich dauerhaft, der Rest der Seite bleibt davon unberührt.
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: tongueOut)
                SnakeSkull()
                    .fill(theme.main)
                SnakeSmile()
                    .stroke(theme.onMain, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                Circle().fill(.white)
                    .frame(width: 30, height: 30)
                    .position(eye)
                Circle().fill(Color(rgb: 0x3B0F27))
                    .frame(width: 17, height: 17)
                    .position(x: eye.x + 3.5, y: eye.y + 1)
                ForEach(Array(SnakeMetrics.neckBeads(width: width, y: line).enumerated()), id: \.offset) { _, point in
                    SnakeBead().position(point)
                }
            }
        }
        .frame(height: SnakeMetrics.crown + SnakeMetrics.thickness / 2 + SnakeMetrics.turn)
        .accessibilityHidden(true)
        .onAppear { tongueOut = true }
    }
}

private struct SnakeNeck: Shape {
    func path(in rect: CGRect) -> Path {
        let y = rect.minY + SnakeMetrics.crown + SnakeMetrics.thickness / 2
        let left = rect.minX + SnakeMetrics.inset
        let head = rect.maxX - SnakeMetrics.margin - SnakeMetrics.tongue - SnakeMetrics.headLength
        var path = Path()
        path.move(to: CGPoint(x: head + 4, y: y))
        path.addLine(to: CGPoint(x: left, y: y))
        path.addArc(center: CGPoint(x: left, y: y + SnakeMetrics.turn), radius: SnakeMetrics.turn,
                    startAngle: .degrees(270), endAngle: .degrees(180), clockwise: true)
        path.addLine(to: CGPoint(x: left - SnakeMetrics.turn, y: y + SnakeMetrics.turn + 0.5))
        return path
    }
}

/// Kopfform. Unten eben wie der Körper, damit der Abstand zur nächsten Zeile überall gleich bleibt.
private struct SnakeSkull: Shape {
    func path(in rect: CGRect) -> Path {
        let length = SnakeMetrics.headLength, height = SnakeMetrics.thickness + SnakeMetrics.crown
        let end = rect.maxX - SnakeMetrics.margin - SnakeMetrics.tongue
        let start = end - length, top = rect.minY, bottom = top + height
        let neck = top + SnakeMetrics.crown, peak = start + length / 2
        return Path { path in
            path.move(to: CGPoint(x: start, y: neck))
            path.addCurve(to: CGPoint(x: peak, y: top),
                          control1: CGPoint(x: start + length * 0.16, y: neck), control2: CGPoint(x: start + length * 0.2, y: top))
            path.addCurve(to: CGPoint(x: end, y: top + height * 0.62),
                          control1: CGPoint(x: peak + (end - peak) * 0.62, y: top), control2: CGPoint(x: end, y: top + height * 0.3))
            path.addCurve(to: CGPoint(x: end - height * 0.46, y: bottom),
                          control1: CGPoint(x: end, y: top + height * 0.86), control2: CGPoint(x: end - height * 0.2, y: bottom))
            path.addLine(to: CGPoint(x: start, y: bottom))
            path.closeSubpath()
        }
    }
}

private struct SnakeSmile: Shape {
    func path(in rect: CGRect) -> Path {
        let length = SnakeMetrics.headLength, height = SnakeMetrics.thickness + SnakeMetrics.crown
        let end = rect.maxX - SnakeMetrics.margin - SnakeMetrics.tongue, bottom = rect.minY + height
        return Path { path in
            path.move(to: CGPoint(x: end - length * 0.36, y: bottom - height * 0.2))
            path.addQuadCurve(to: CGPoint(x: end - length * 0.06, y: bottom - height * 0.27),
                              control: CGPoint(x: end - length * 0.18, y: bottom - height * 0.13))
        }
    }
}

/// Zunge: endet ausgestreckt genau am Seitenrand.
private struct SnakeTongue: Shape {
    func path(in rect: CGRect) -> Path {
        let end = rect.maxX - SnakeMetrics.margin - SnakeMetrics.tongue
        let y = rect.minY + (SnakeMetrics.thickness + SnakeMetrics.crown) * 0.66
        return Path { path in
            path.move(to: CGPoint(x: end - 6, y: y))
            path.addLine(to: CGPoint(x: end + 17, y: y))
            path.addLine(to: CGPoint(x: end + 28, y: y - 8))
            path.move(to: CGPoint(x: end + 17, y: y))
            path.addLine(to: CGPoint(x: end + 28, y: y + 8))
        }
    }
}

/// Auslaufender Schwanz, immer in der Farbe des erledigten Teils.
struct SnakeTail: View {
    let index: Int

    var body: some View {
        SnakeTailShape(startsRight: !index.isMultiple(of: 2))
            .fill(SnakeMetrics.doneColor)
            .frame(height: SnakeMetrics.tailHeight)
            .accessibilityHidden(true)
    }
}

/// Übernimmt in der Mitte der Kehre. Krümmung und Breite nehmen von dort stetig ab, so entsteht kein Knick.
private struct SnakeTailShape: Shape {
    let startsRight: Bool

    func path(in rect: CGRect) -> Path {
        let side: CGFloat = startsRight ? 1 : -1
        let steps = 64
        let length: CGFloat = 240
        let sweep: CGFloat = 110 * .pi / 180
        let stride = length / CGFloat(steps)
        let fade = length / (SnakeMetrics.turn * sweep) - 1
        let distance = SnakeMetrics.inset - SnakeMetrics.turn
        var x = startsRight ? rect.maxX - distance : rect.minX + distance
        var y = rect.minY
        var heading: CGFloat = .pi / 2
        var inner: [CGPoint] = []
        var outer: [CGPoint] = []
        for step in 0...steps {
            let share = CGFloat(step) / CGFloat(steps)
            let half = SnakeMetrics.thickness / 2 * pow(max(0, cos(share * .pi / 2)), 1.1)
            let dx = side * sin(heading) * half, dy = cos(heading) * half
            inner.append(CGPoint(x: x - dx, y: y + dy))
            outer.append(CGPoint(x: x + dx, y: y - dy))
            let ahead = max(0, 1 - share - 0.5 / CGFloat(steps))
            let bend = pow(ahead, fade) / SnakeMetrics.turn * stride
            x += side * cos(heading + bend / 2) * stride
            y += sin(heading + bend / 2) * stride
            heading += bend
        }
        var path = Path()
        path.addLines(inner + outer.reversed())
        path.closeSubpath()
        return path
    }
}
