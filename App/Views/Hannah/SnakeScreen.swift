import RestzeitCore
import SwiftData
import SwiftUI

/// Übersicht im Spielmodus. Jede Windung trägt einen Eintrag, der Kopf schaut zur nächsten Belohnung.
struct SnakeScreen: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(FreshItems.self) private var fresh
    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query private var points: [PointEntry]
    @Query(sort: \RewardItem.cost) private var rewards: [RewardItem]

    private var balance: Int { points.reduce(0) { $0 + $1.amount } }

    private var goal: RewardItem? {
        guard let cost = RewardEngine.nextGoal(costs: rewards.map(\.cost), balance: balance) else { return nil }
        return rewards.first { $0.cost == cost }
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.overviewPath) {
            TimelineView(.everyMinute) { timeline in
                content(now: timeline.date)
            }
            .background(theme.page.ignoresSafeArea())
            .navigationTitle(HannahInfo.name)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { PointsBadge(points: balance) }
            }
            .navigationDestination(for: Route.self) { RouteDestination(route: $0) }
            .safeAreaInset(edge: .bottom, spacing: 0) { feedBar }
        }
    }

    private func content(now: Date) -> some View {
        let active = activeItems(now: now)
        let done = doneToday(now: now)
        return ScrollView {
            LazyVStack(spacing: 0) {
                if let goal {
                    Button {
                        router.selectedTab = .rewards
                    } label: {
                        GoalCard(reward: goal, points: balance)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                if active.isEmpty && done.isEmpty {
                    hungry
                } else {
                    SnakeHead()
                    ForEach(Array(active.enumerated()), id: \.element.id) { index, item in
                        SnakeRow(index: index, isDone: false, nextIsDone: index == active.count - 1) {
                            SnakeLabel(item: item, now: now)
                        }
                    }
                    ForEach(Array(done.enumerated()), id: \.element.id) { index, item in
                        SnakeRow(index: active.count + index, isDone: true, nextIsDone: true) {
                            DoneLabel(title: item.title)
                        }
                    }
                    SnakeTail(index: active.count + done.count)
                }
            }
            .padding(.bottom, 24)
            .animation(.snappy(duration: 0.4), value: active.map(\.id))
        }
    }

    private var hungry: some View {
        VStack(spacing: 6) {
            SnakeHead()
            Text(L("Die Schlange hat Hunger", "The snake is hungry"))
                .font(.title3.weight(.bold))
                .foregroundStyle(theme.ink)
            Text(L("Füttere sie mit deiner ersten Aufgabe.", "Feed it your first task."))
                .foregroundStyle(theme.ink2)
        }
    }

    private var feedBar: some View {
        HStack(spacing: 10) {
            Button {
                router.quickEntry = QuickEntryRequest()
            } label: {
                Label(L("Füttern", "Feed"), systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(theme.page)
                    .padding(.horizontal, 22)
                    .frame(minHeight: 52)
                    .background(theme.ink, in: Capsule())
            }
            Button {
                router.quickEntry = QuickEntryRequest(startsDictation: true)
            } label: {
                Image(systemName: "mic.fill")
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                    .frame(width: 52, height: 52)
                    .background(theme.card, in: Circle())
            }
            .accessibilityLabel(L("Eintrag einsprechen", "Dictate an entry"))
            Spacer()
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }

    // MARK: Daten

    private func activeItems(now: Date) -> [CountdownItem] {
        let calendar = AppFormat.calendar
        let open = items.filter { $0.schedule.isActive(now: now, calendar: calendar) }
        let byID = Dictionary(open.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return OverviewPlanner.flat(open.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: calendar, showCompleted: false)
            .compactMap { byID[$0] }
    }

    /// Heute Erledigtes hängt als heller Schwanz an der Schlange.
    private func doneToday(now: Date) -> [CountdownItem] {
        let calendar = AppFormat.calendar
        return Array(items.filter { item in
            guard item.isCompleted, let date = item.completedAt else { return false }
            return calendar.isDate(date, inSameDayAs: now)
        }.prefix(5))
    }
}

// MARK: - Beschriftung

private struct SnakeLabel: View {
    @Environment(\.theme) private var theme
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    let item: CountdownItem
    let now: Date
    @State private var isChecking = false

    var body: some View {
        HStack(spacing: 10) {
            if item.kind == .task {
                Button(action: complete) {
                    ZStack {
                        Circle().strokeBorder(theme.onMain, lineWidth: 3)
                        Image(systemName: "checkmark")
                            .font(.footnote.weight(.heavy))
                            .foregroundStyle(theme.onMain)
                            .opacity(isChecking ? 1 : 0)
                            .scaleEffect(isChecking ? 1 : 0.3)
                    }
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle().inset(by: -8))
                }
                .sensoryFeedback(.success, trigger: isChecking) { _, isOn in isOn }
                .accessibilityLabel(L("Als erledigt markieren", "Mark as done"))
            } else {
                Image(systemName: item.symbolName)
                    .font(.headline)
                    .foregroundStyle(theme.onMain)
                    .frame(width: 28)
                    .accessibilityHidden(true)
            }
            Button {
                router.overviewPath.append(.item(item.id))
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(item.title)
                            .font(.headline)
                            .lineLimit(1)
                        Text(Countdown.phrase(for: item.schedule, now: now, calendar: AppFormat.calendar))
                            .font(.caption.weight(.semibold))
                            .opacity(0.9)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if item.kind == .task {
                        Text("+\(value)")
                            .font(.subheadline.weight(.heavy))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(theme.onMain)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .animation(.bouncy, value: isChecking)
    }

    /// Punkte, die es jetzt gäbe.
    private var value: Int {
        let late = item.schedule.state(now: now, calendar: AppFormat.calendar) == .overdue ? 1 : 0
        return RewardEngine.points(rules: AppSettings.rewardRules, itemPoints: item.points, daysLate: late)
    }

    private func complete() {
        guard !isChecking else { return }
        isChecking = true
        let earned = value
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            let title = item.title
            let target = item
            let context = self.context
            guard ItemActions.complete(target, in: context) != nil else { return }
            toasts.show(L("Mampf! „\(title)“ bringt \(earned) Punkte", "Yum! “\(title)” earns \(earned) points"),
                        systemImage: "star.fill", actionTitle: L("Rückgängig", "Undo")) {
                ItemActions.undoLastCompletion(target, in: context)
            }
            isChecking = false
        }
    }
}

private struct DoneLabel: View {
    @Environment(\.theme) private var theme
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .font(.title3.weight(.bold))
                .frame(width: 28)
            Text(title)
                .font(.headline)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(theme.ink)
        .accessibilityElement(children: .combine)
        .accessibilityValue(L("Erledigt", "Done"))
    }
}

// MARK: - Körper

/// Maße der Schlange. Jede Zeile zeichnet ihr eigenes Stück; an den Zeilengrenzen liegen die Kurven
/// senkrecht aneinander, dadurch ist der Körper beliebig lang.
private enum SnakeMetrics {
    static let pitch: CGFloat = 92
    static let thickness: CGFloat = 64
    static let turn: CGFloat = 46
    /// Abstand der Kurvenmitte vom Rand.
    static let inset: CGFloat = 96
    /// Erledigter Teil. Deckend, damit sich überlappende Stücke nicht abzeichnen.
    static let doneColor = Color(light: 0xF7B5CF, dark: 0x6E2A52)
}

private struct SnakeRow<Content: View>: View {
    @Environment(\.theme) private var theme
    let index: Int
    let isDone: Bool
    let nextIsDone: Bool
    @ViewBuilder let content: Content

    var body: some View {
        // Zeile 0 kommt von links aus dem Kopf und läuft nach rechts, die nächste zurück.
        let runsRight = index.isMultiple(of: 2)
        let color = isDone ? SnakeMetrics.doneColor : theme.main
        ZStack {
            SnakeSegment(runsRight: runsRight, part: .entry)
                .stroke(color, style: StrokeStyle(lineWidth: SnakeMetrics.thickness))
            SnakeSegment(runsRight: runsRight, part: .exit)
                .stroke(nextIsDone ? SnakeMetrics.doneColor : color, style: StrokeStyle(lineWidth: SnakeMetrics.thickness))
            SnakeSegment(runsRight: runsRight, part: .body)
                .stroke(color, style: StrokeStyle(lineWidth: SnakeMetrics.thickness, lineCap: nextIsDone && !isDone ? .round : .butt))
            if !isDone && !nextIsDone {
                HStack {
                    if runsRight { Spacer() }
                    SnakeScale()
                    if !runsRight { Spacer() }
                }
                .padding(.horizontal, SnakeMetrics.inset - SnakeMetrics.turn - 10)
                .offset(y: SnakeMetrics.pitch / 2)
            }
            content
                .padding(.leading, SnakeMetrics.inset - 22)
                .padding(.trailing, SnakeMetrics.inset - 26)
        }
        .frame(height: SnakeMetrics.pitch)
        .transition(.opacity)
    }
}

/// Teilstück des Körpers in einer Zeile.
private struct SnakeSegment: Shape {
    enum Part { case entry, body, exit }
    let runsRight: Bool
    let part: Part

    func path(in rect: CGRect) -> Path {
        let left = rect.minX + SnakeMetrics.inset
        let right = rect.maxX - SnakeMetrics.inset
        let turn = SnakeMetrics.turn
        let start = runsRight ? left : right
        let end = runsRight ? right : left
        var path = Path()
        switch part {
        case .entry:
            // Viertelbogen von der oberen Kante zur Mitte, mit etwas Überstand gegen Haarlinien.
            let side = runsRight ? start - turn : start + turn
            path.move(to: CGPoint(x: side, y: rect.minY - 0.5))
            path.addLine(to: CGPoint(x: side, y: rect.minY))
            path.addArc(center: CGPoint(x: start, y: rect.minY), radius: turn,
                        startAngle: .degrees(runsRight ? 180 : 0), endAngle: .degrees(90), clockwise: runsRight)
            path.addLine(to: CGPoint(x: start + (runsRight ? 1 : -1), y: rect.midY))
        case .body:
            path.move(to: CGPoint(x: start, y: rect.midY))
            path.addLine(to: CGPoint(x: end, y: rect.midY))
        case .exit:
            let side = runsRight ? end + turn : end - turn
            path.move(to: CGPoint(x: end - (runsRight ? 1 : -1), y: rect.midY))
            path.addLine(to: CGPoint(x: end, y: rect.midY))
            path.addArc(center: CGPoint(x: end, y: rect.maxY), radius: turn,
                        startAngle: .degrees(270), endAngle: .degrees(runsRight ? 0 : 180), clockwise: !runsRight)
            path.addLine(to: CGPoint(x: side, y: rect.maxY + 0.5))
        }
        return path
    }
}

private struct SnakeScale: View {
    @Environment(\.theme) private var theme

    var body: some View {
        Rectangle()
            .fill(theme.signal)
            .frame(width: 19, height: 19)
            .rotationEffect(.degrees(45))
            .accessibilityHidden(true)
    }
}

/// Kopf mit Auge, Lächeln und Zunge.
private struct SnakeHead: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tongueOut = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let y: CGFloat = 52
            let left = SnakeMetrics.inset
            ZStack(alignment: .topLeading) {
                // Hals bis zur ersten Kurve
                Path { path in
                    path.move(to: CGPoint(x: width - 150, y: y))
                    path.addLine(to: CGPoint(x: left, y: y))
                    path.addArc(center: CGPoint(x: left, y: y + SnakeMetrics.turn), radius: SnakeMetrics.turn,
                                startAngle: .degrees(270), endAngle: .degrees(180), clockwise: true)
                    path.addLine(to: CGPoint(x: left - SnakeMetrics.turn, y: y + SnakeMetrics.turn + 0.5))
                }
                .stroke(theme.main, style: StrokeStyle(lineWidth: SnakeMetrics.thickness))
                tongue(at: CGPoint(x: width - 34, y: y + 4))
                    .offset(x: tongueOut ? 5 : -9)
                head(from: width - 180, to: width - 34, y: y)
                    .fill(theme.main)
                Circle().fill(.white).frame(width: 25, height: 25).offset(x: width - 104, y: y - 29)
                Circle().fill(Color(rgb: 0x3B0F27)).frame(width: 12, height: 12).offset(x: width - 94, y: y - 23)
                Path { path in
                    path.move(to: CGPoint(x: width - 86, y: y + 18))
                    path.addQuadCurve(to: CGPoint(x: width - 42, y: y + 10), control: CGPoint(x: width - 60, y: y + 28))
                }
                .stroke(theme.onMain, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                ForEach(0..<3, id: \.self) { index in
                    SnakeScale().offset(x: left + 14 + CGFloat(index) * 38, y: y - 9)
                }
            }
        }
        .frame(height: 52 + SnakeMetrics.turn)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { tongueOut = true }
        }
    }

    private func head(from start: CGFloat, to end: CGFloat, y: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: start, y: y - 32))
            path.addCurve(to: CGPoint(x: start + 70, y: y - 46), control1: CGPoint(x: start + 28, y: y - 32), control2: CGPoint(x: start + 38, y: y - 46))
            path.addCurve(to: CGPoint(x: end, y: y + 2), control1: CGPoint(x: start + 118, y: y - 46), control2: CGPoint(x: end, y: y - 24))
            path.addCurve(to: CGPoint(x: start + 70, y: y + 44), control1: CGPoint(x: end, y: y + 28), control2: CGPoint(x: start + 118, y: y + 44))
            path.addCurve(to: CGPoint(x: start, y: y + 32), control1: CGPoint(x: start + 38, y: y + 44), control2: CGPoint(x: start + 28, y: y + 32))
            path.closeSubpath()
        }
    }

    private func tongue(at point: CGPoint) -> some View {
        Path { path in
            path.move(to: CGPoint(x: point.x - 8, y: point.y))
            path.addLine(to: CGPoint(x: point.x + 12, y: point.y))
            path.addLine(to: CGPoint(x: point.x + 22, y: point.y - 8))
            path.move(to: CGPoint(x: point.x + 12, y: point.y))
            path.addLine(to: CGPoint(x: point.x + 22, y: point.y + 8))
        }
        .stroke(theme.over, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
    }
}

/// Auslaufender Schwanz.
private struct SnakeTail: View {
    let index: Int

    var body: some View {
        TaperedTail(runsRight: index.isMultiple(of: 2))
            .fill(SnakeMetrics.doneColor)
            .frame(height: 96)
            .accessibilityHidden(true)
    }
}

private struct TaperedTail: Shape {
    let runsRight: Bool

    func path(in rect: CGRect) -> Path {
        let sign: CGFloat = runsRight ? 1 : -1
        let startX = runsRight ? rect.minX + SnakeMetrics.inset - SnakeMetrics.turn : rect.maxX - SnakeMetrics.inset + SnakeMetrics.turn
        let points = [
            CGPoint(x: startX, y: rect.minY),
            CGPoint(x: startX, y: rect.minY + 62),
            CGPoint(x: startX + sign * 96, y: rect.minY + 22),
            CGPoint(x: startX + sign * 172, y: rect.minY + 74)
        ]
        // Kubische Bézierkurve abtasten und beidseits versetzen; die Breite nimmt zum Ende hin ab.
        let steps = 28
        var upper: [CGPoint] = []
        var lower: [CGPoint] = []
        for step in 0...steps {
            let t = CGFloat(step) / CGFloat(steps), u = 1 - t
            let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
            let x = a * points[0].x + b * points[1].x + c * points[2].x + d * points[3].x
            let y = a * points[0].y + b * points[1].y + c * points[2].y + d * points[3].y
            let dx = 3 * u * u * (points[1].x - points[0].x) + 6 * u * t * (points[2].x - points[1].x) + 3 * t * t * (points[3].x - points[2].x)
            let dy = 3 * u * u * (points[1].y - points[0].y) + 6 * u * t * (points[2].y - points[1].y) + 3 * t * t * (points[3].y - points[2].y)
            let length = max(0.001, (dx * dx + dy * dy).squareRoot())
            let half = SnakeMetrics.thickness / 2 * (1 - 0.88 * t)
            upper.append(CGPoint(x: x - dy / length * half, y: y + dx / length * half))
            lower.append(CGPoint(x: x + dy / length * half, y: y - dx / length * half))
        }
        var path = Path()
        path.addLines(upper + lower.reversed())
        path.closeSubpath()
        return path
    }
}
