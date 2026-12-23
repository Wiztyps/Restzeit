import RestzeitCore
import SwiftData
import SwiftUI

struct StatisticsScreen: View {
    var body: some View {
        NavigationStack { StatisticsContent() }
    }
}

/// Statistik: erst die Antwort („Schaffe ich meine Termine?“), dann der Verlauf, dann der Ausblick.
/// Ohne eigenen Navigationsstapel, damit sie im Spielmodus auch aus den Einstellungen aufgeht.
struct StatisticsContent: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Query private var allItems: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspaceRaw = Workspace.personal.rawValue

    @State private var period: StatsPeriod = .month

    private var calendar: Calendar { AppFormat.calendar }

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
        }
        .background(theme.page.ignoresSafeArea())
        .navigationTitle(L("Statistik", "Statistics"))
    }

    @ViewBuilder
    private var content: some View {
        let items = statsItems
        let now = Date.now
        let stats = StatisticsEngine.period(period, items: items, now: now, calendar: calendar)
        let weeks = StatisticsEngine.upcomingPerWeek(items: items, now: now, weeks: 8, calendar: calendar)
        VStack(spacing: 10) {
            SegmentBar(StatsPeriod.allCases.map { ($0, $0.title) }, selection: $period)
            if items.isEmpty {
                StatsCard {
                    EmptyHint(
                        title: L("Noch keine Zahlen", "No numbers yet"), systemImage: "chart.bar",
                        message: L("Sobald du Einträge anlegst und abhakst, entsteht hier deine Auswertung.",
                                   "As soon as you add and check off entries, your statistics appear here.")
                    )
                }
            } else {
                OnTimeCard(stats: stats, period: period)
                HStack(spacing: 10) {
                    NumberCard(value: AppFormat.number(stats.completed), title: L("Erledigt", "Completed"))
                    NumberCard(value: AppFormat.number(stats.onTimeStreak), title: L("Pünktlich in Folge", "On time in a row"))
                }
                StatsSection(title: L("Verlauf", "History"), detail: period.subtitle) {
                    HistoryBars(buckets: stats.buckets, period: period)
                }
                StatsSection(title: L("Was kommt auf dich zu?", "What is coming up?"), detail: L("je Woche", "per week")) {
                    UpcomingBars(weeks: weeks)
                }
                byList(items, now: now)
                oftenLate(items)
            }
        }
        .animation(.snappy(duration: 0.3), value: period)
    }

    // MARK: Abschnitte

    @ViewBuilder
    private func byList(_ items: [StatsItem], now: Date) -> some View {
        let shares = StatisticsEngine.categoryShares(items: items, now: now, calendar: calendar)
        if !shares.isEmpty {
            let highest = shares.map(\.count).max() ?? 1
            StatsSection(title: L("Offen nach Liste", "Open by list"), detail: AppFormat.number(shares.map(\.count).reduce(0, +))) {
                VStack(spacing: 12) {
                    ForEach(shares.prefix(6)) { share in
                        let category = categories.first { $0.id == share.categoryID }
                        ShareBar(
                            name: category?.name ?? L("Ohne Liste", "No list"),
                            value: share.count,
                            fraction: Double(share.count) / Double(highest),
                            color: category.map { Color.list($0.colorHex) } ?? theme.ink2
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func oftenLate(_ items: [StatsItem]) -> some View {
        let late = StatisticsEngine.frequentlyLate(items: items, calendar: calendar, limit: 3)
        if !late.isEmpty {
            StatsSection(title: L("Oft zu spät", "Often late"), detail: nil) {
                VStack(spacing: 0) {
                    ForEach(late) { entry in
                        Button {
                            router.open(itemID: entry.id)
                        } label: {
                            LateRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                        if entry.id != late.last?.id {
                            Rectangle().fill(theme.line).frame(height: 1)
                        }
                    }
                }
            }
        }
    }

    private var statsItems: [StatsItem] {
        let workspace = Workspace(rawValue: workspaceRaw) ?? .personal
        let isSeparated = workspacesEnabled && !AppSettings.hannahActive
        return allItems
            .filter { !isSeparated || workspace.contains($0.workspaceRaw) }
            .map { item in
                StatsItem(
                    id: item.id, title: item.title, categoryID: item.category?.id, schedule: item.schedule,
                    completions: (item.completions ?? []).map {
                        StatsCompletion(completedAt: $0.completedAt, dueDate: $0.dueDate, wasSkipped: $0.wasSkipped, hadDueDate: $0.hadDueDate)
                    }
                )
            }
    }
}

// MARK: - Karten

private struct StatsCard<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
    }
}

private struct StatsSection<Content: View>: View {
    let title: String
    let detail: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 7) {
            SectionTitle(title: title, detail: detail)
                .padding(.horizontal, 4)
            StatsCard { content }
        }
        .padding(.top, 8)
    }
}

/// Die wichtigste Zahl: Anteil pünktlich erledigter Aufgaben.
private struct OnTimeCard: View {
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    let stats: PeriodStats
    let period: StatsPeriod

    var body: some View {
        let layout = typeSize.isAccessibilitySize
        Group {
            if layout {
                VStack(alignment: .leading, spacing: 14) { ring; text }
            } else {
                HStack(spacing: 16) { ring; text }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.main, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var ring: some View {
        ZStack {
            ProgressRing(progress: stats.rate ?? 0, tint: theme.signal, track: theme.main2, lineWidth: 9)
                .accessibilityHidden(true)
            Text(stats.rate.map { "\(Int(($0 * 100).rounded())) %" } ?? "-")
                .font(.system(size: 21, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(theme.onMain)
                .contentTransition(.numericText())
        }
        .frame(width: 86, height: 86)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(L("Pünktlich erledigt", "Done on time"))
                .font(.title3.weight(.bold))
            Text(sentence)
                .font(.subheadline)
                .opacity(0.9)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(theme.onMain)
    }

    private var sentence: String {
        guard stats.rated > 0 else {
            return L("In diesem Zeitraum wurde noch keine Aufgabe mit Termin erledigt.",
                     "No task with a date has been completed in this period yet.")
        }
        var text = L("\(stats.onTime) von \(stats.rated) Aufgaben mit Termin.", "\(stats.onTime) of \(stats.rated) tasks with a date.")
        if let change = stats.change, change != 0 {
            text += change > 0
                ? L(" Das sind \(change) Prozentpunkte mehr als im Zeitraum davor.", " That is \(change) percentage points more than in the period before.")
                : L(" Das sind \(-change) Prozentpunkte weniger als im Zeitraum davor.", " That is \(-change) percentage points less than in the period before.")
        } else if let delay = stats.averageDelayDays {
            let days = delay.formatted(.number.precision(.fractionLength(0...1)).locale(AppFormat.locale))
            text += L(" Verspätete brauchten im Schnitt \(days) Tage länger.", " Late ones took \(days) days longer on average.")
        }
        return text
    }
}

private struct NumberCard: View {
    @Environment(\.theme) private var theme
    let value: String
    let title: String

    var body: some View {
        StatsCard {
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.ink)
                    .contentTransition(.numericText())
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Balken

/// Erledigungen je Tag, Woche oder Monat; verspätete heben sich ab.
private struct HistoryBars: View {
    @Environment(\.theme) private var theme
    let buckets: [CompletionBucket]
    let period: StatsPeriod
    private let height: CGFloat = 96

    var body: some View {
        let highest = max(1, buckets.map(\.total).max() ?? 1)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: period == .year ? 5 : 9) {
                ForEach(buckets) { bucket in
                    VStack(spacing: 5) {
                        Text(bucket.total == 0 ? " " : "\(bucket.total)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(theme.ink2)
                        VStack(spacing: 2) {
                            if bucket.late > 0 {
                                bar(bucket.late, highest: highest, color: theme.over.opacity(0.75))
                            }
                            if bucket.onTime > 0 {
                                bar(bucket.onTime, highest: highest, color: theme.accent)
                            }
                            if bucket.total == 0 {
                                Rectangle().fill(theme.line).frame(height: 2)
                            }
                        }
                        .frame(height: height, alignment: .bottom)
                        Text(label(bucket.start))
                            .font(.caption2)
                            .foregroundStyle(theme.ink2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityTitle(bucket.start))
                    .accessibilityValue(L("\(bucket.onTime) pünktlich, \(bucket.late) verspätet", "\(bucket.onTime) on time, \(bucket.late) late"))
                }
            }
            if buckets.contains(where: { $0.late > 0 }) {
                HStack(spacing: 16) {
                    legend(theme.accent, L("Pünktlich", "On time"))
                    legend(theme.over.opacity(0.75), L("Verspätet", "Late"))
                }
            }
        }
    }

    private func bar(_ value: Int, highest: Int, color: Color) -> some View {
        RoundedRectangle(cornerRadius: min(5, theme.controlRadius / 2), style: .continuous)
            .fill(color)
            .frame(maxWidth: 30)
            .frame(height: max(4, height * CGFloat(value) / CGFloat(highest) - 2))
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color).frame(width: 10, height: 10)
            Text(text).font(.caption).foregroundStyle(theme.ink2)
        }
        .accessibilityHidden(true)
    }

    private func label(_ date: Date) -> String {
        let style = Date.FormatStyle(locale: AppFormat.locale, calendar: AppFormat.calendar)
        switch period {
        case .week: return date.formatted(style.weekday(.abbreviated)).replacingOccurrences(of: ".", with: "")
        case .month: return date.formatted(style.day().month(.defaultDigits))
        case .year: return date.formatted(style.month(.narrow))
        }
    }

    private func accessibilityTitle(_ date: Date) -> String {
        switch period {
        case .week: return AppFormat.fullDay(date)
        case .month: return L("Woche ab \(AppFormat.dates.short(date))", "Week of \(AppFormat.dates.short(date))")
        case .year: return AppFormat.monthTitle(date)
        }
    }
}

/// Termine der nächsten Wochen; die laufende Woche ist hervorgehoben.
private struct UpcomingBars: View {
    @Environment(\.theme) private var theme
    let weeks: [WeekBucket]
    private let height: CGFloat = 84

    var body: some View {
        let highest = max(1, weeks.map { $0.tasks + $0.events }.max() ?? 1)
        HStack(alignment: .bottom, spacing: 7) {
            ForEach(Array(weeks.enumerated()), id: \.element.id) { index, week in
                let total = week.tasks + week.events
                VStack(spacing: 5) {
                    Text("\(total)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(index == 0 ? theme.accent : theme.ink2)
                    RoundedRectangle(cornerRadius: min(6, theme.controlRadius / 2), style: .continuous)
                        .fill(index == 0 ? theme.accent : theme.accent.opacity(0.28))
                        .frame(maxWidth: 28)
                        .frame(height: max(3, height * CGFloat(total) / CGFloat(highest)))
                    Text(label(week.weekStart))
                        .font(.caption2)
                        .foregroundStyle(index == 0 ? theme.ink : theme.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L("Woche ab \(AppFormat.dates.short(week.weekStart))", "Week of \(AppFormat.dates.short(week.weekStart))"))
                .accessibilityValue(L("\(week.tasks) Aufgaben, \(week.events) Ereignisse", "\(week.tasks) tasks, \(week.events) events"))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func label(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: AppFormat.locale, calendar: AppFormat.calendar).day().month(.defaultDigits))
    }
}

private struct ShareBar: View {
    @Environment(\.theme) private var theme
    let name: String
    let value: Int
    let fraction: Double
    let color: Color

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text(name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                Spacer()
                Text("\(value)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
            }
            GeometryReader { proxy in
                Capsule().fill(theme.fill)
                Capsule().fill(color).frame(width: max(8, proxy.size.width * fraction))
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct LateRow: View {
    @Environment(\.theme) private var theme
    let entry: LateItem

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.ink2)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private var detail: String {
        let days = Int(entry.averageDelayDays.rounded())
        return L("\(entry.lateCount) von \(entry.totalCount)-mal, im Schnitt \(AppText.days(max(1, days)))",
                 "\(entry.lateCount) of \(entry.totalCount) times, \(AppText.days(max(1, days))) on average")
    }
}
