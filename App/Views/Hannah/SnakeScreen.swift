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
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.eventsInOverview, store: AppGroup.defaults) private var eventsInOverview = true
    @State private var showFilter = false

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
            .navigationTitle(AppInfo.name)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { TodayLabel(isShort: true) }.withoutGlass()
                // Zusammen in einem Feld: Zwei brauchen in der Leiste so viel Rand, dass der Punktestand auf kleinen iPhones
                // über den Bildschirm hinausragt.
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 3) {
                        filterButton
                        PointsBadge(points: balance)
                    }
                    .barTextSize()
                }.withoutGlass()
            }
            .navigationDestination(for: Route.self) { RouteDestination(route: $0) }
            .safeAreaInset(edge: .bottom, spacing: 0) { feedBar }
        }
        .sheet(isPresented: $showFilter) { ListSettingsSheet() }
    }

    /// Kurze Schlange statt hundert Kalendertermine: einzelne Listen und Kalender ausblenden.
    private var filterButton: some View {
        let isActive = !eventsInOverview || !HiddenLists(raw: hiddenRaw).isEmpty
        return Button {
            showFilter = true
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isActive ? theme.onAccent : theme.accent)
                .frame(width: 34, height: 34)
                .background(isActive ? theme.accent : theme.card, in: Circle())
                // Die Fläche zum Antippen ist größer als der Kreis.
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L("Ein- und ausblenden", "Show and hide"))
    }

    private func isVisible(_ item: CountdownItem, hidden: HiddenLists) -> Bool {
        ((eventsInOverview || item.kind == .task) && !hidden.hides(item)) || fresh.ids.contains(item.id)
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
                    .padding(.horizontal, SnakeMetrics.margin)
                    .padding(.bottom, 18)
                }
                if active.isEmpty && done.isEmpty {
                    hungry
                } else {
                    SnakeHead()
                    ForEach(Array(active.enumerated()), id: \.element.id) { index, item in
                        SnakeRow(index: index, isDone: false) { SnakeLabel(item: item, now: now) }
                    }
                    ForEach(Array(done.enumerated()), id: \.element.id) { index, item in
                        SnakeRow(index: active.count + index, isDone: true) { DoneLabel(title: item.title) }
                    }
                    SnakeTail(index: active.count + done.count)
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 24)
            .animation(.snappy(duration: 0.4), value: active.map(\.id))
        }
    }

    private var hungry: some View {
        VStack(spacing: 6) {
            VStack(spacing: 0) {
                SnakeHead()
                SnakeTail(index: 0)
            }
            Text(L("Die Schlange hat Hunger", "The snake is hungry"))
                .font(.title3.weight(.bold))
                .foregroundStyle(theme.ink)
                .padding(.top, 10)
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
        .padding(.horizontal, SnakeMetrics.margin)
        .padding(.bottom, 10)
    }

    // MARK: Daten

    private func activeItems(now: Date) -> [CountdownItem] {
        let calendar = AppFormat.calendar
        let hidden = HiddenLists(raw: hiddenRaw)
        let open = items.filter { isVisible($0, hidden: hidden) && $0.schedule.isActive(now: now, calendar: calendar) }
        let byID = Dictionary(open.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return OverviewPlanner.flat(open.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: calendar, showCompleted: false)
            .compactMap { byID[$0] }
    }

    /// Heute Erledigtes hängt als heller Schwanz an der Schlange.
    private func doneToday(now: Date) -> [CountdownItem] {
        let calendar = AppFormat.calendar
        let hidden = HiddenLists(raw: hiddenRaw)
        return Array(items.filter { item in
            guard item.isCompleted, isVisible(item, hidden: hidden), let date = item.completedAt else { return false }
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
                    CheckRing(isOn: isChecking, color: theme.onMain)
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

/// Kreis zum Abhaken. Offen und erledigt gleich groß, damit die Spalte bündig bleibt.
private struct CheckRing: View {
    let isOn: Bool
    let color: Color

    var body: some View {
        ZStack {
            Circle().strokeBorder(color, lineWidth: 3)
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(color)
                .opacity(isOn ? 1 : 0)
                .scaleEffect(isOn ? 1 : 0.3)
        }
        .frame(width: 28, height: 28)
    }
}

private struct DoneLabel: View {
    @Environment(\.theme) private var theme
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            CheckRing(isOn: true, color: theme.ink)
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
