import Charts
import RestzeitCore
import SwiftData
import SwiftUI

// MARK: - Datengrundlage

extension CountdownItem {
    /// Wertfreie Kopie für die Auswertung im Kern-Paket.
    var statsItem: StatsItem {
        StatsItem(
            id: id,
            title: title,
            categoryID: category?.id,
            schedule: schedule,
            completions: (completions ?? []).map {
                StatsCompletion(completedAt: $0.completedAt, dueDate: $0.dueDate, wasSkipped: $0.wasSkipped)
            }
        )
    }
}

/// Alle Kennzahlen eines Zeitpunkts – einmal berechnet, von den Karten nur gelesen.
struct StatisticsSnapshot {
    static let weekCount = 8
    static let monthCount = 6

    let summary: StatsSummary
    let weeks: [WeekBucket]
    let months: [MonthBucket]
    let shares: [CategoryShare]
    let late: [LateItem]
    let completedTotal: Int
    let skippedTotal: Int

    init(items: [CountdownItem], now: Date, calendar: Calendar) {
        let stats = items.map(\.statsItem)
        summary = StatisticsEngine.summary(items: stats, now: now, calendar: calendar)
        weeks = StatisticsEngine.upcomingPerWeek(items: stats, now: now, weeks: Self.weekCount, calendar: calendar)
        months = StatisticsEngine.completionsPerMonth(items: stats, now: now, months: Self.monthCount, calendar: calendar)
        shares = StatisticsEngine.categoryShares(items: stats, now: now, calendar: calendar)
        late = StatisticsEngine.frequentlyLate(items: stats, calendar: calendar, limit: 5)
        let all = stats.flatMap(\.completions)
        completedTotal = all.filter { !$0.wasSkipped }.count
        skippedTotal = all.filter(\.wasSkipped).count
    }
}

// MARK: - Bildschirm

struct StatisticsScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router

    @Query private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                content(now: timeline.date)
            }
            .navigationTitle("Statistik")
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .item(let id):
                    ItemDetailLoader(itemID: id)
                }
            }
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        if items.isEmpty {
            ContentUnavailableView {
                Label("Noch keine Auswertung", systemImage: "chart.bar.xaxis")
            } description: {
                Text("Sobald du Aufgaben und Ereignisse anlegst und erledigst, siehst du hier, was ansteht und wie pünktlich du bist.")
            } actions: {
                Button("Neuer Eintrag") { router.showingNewItem = true }
                    .buttonStyle(.borderedProminent)
                Button("Beispiele laden") { SampleData.insert(into: context) }
            }
        } else {
            let calendar = AppFormat.calendar
            let snapshot = StatisticsSnapshot(items: items, now: now, calendar: calendar)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    KeyFiguresGrid(summary: snapshot.summary)
                    UpcomingWeeksCard(
                        weeks: snapshot.weeks,
                        overdueCount: snapshot.summary.overdueTasks,
                        now: now,
                        calendar: calendar
                    )
                    CompletionsCard(months: snapshot.months, calendar: calendar)
                    CategoryCard(shares: snapshot.shares, categories: categories)
                    LateItemsCard(late: snapshot.late, items: items)
                    footer(snapshot)
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
        }
    }

    private func footer(_ snapshot: StatisticsSnapshot) -> some View {
        let done = snapshot.completedTotal == 1 ? "1 Erledigung" : "\(snapshot.completedTotal) Erledigungen"
        let skipped = snapshot.skippedTotal == 1 ? "1 übersprungener Termin" : "\(snapshot.skippedTotal) übersprungene Termine"
        return Text("Insgesamt \(done) und \(skipped) im Verlauf. Pünktlich heißt: spätestens am Tag der Fälligkeit erledigt. Übersprungene Termine zählen nicht mit.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
    }
}

// MARK: - Kennzahlen

private struct KeyFiguresGrid: View {
    let summary: StatsSummary

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            StatTile(
                label: "Offene Aufgaben",
                value: "\(summary.openTasks)",
                caption: summary.upcomingEvents == 1 ? "dazu 1 Ereignis" : "dazu \(summary.upcomingEvents) Ereignisse",
                systemImage: "checklist"
            )
            if summary.overdueTasks > 0 {
                StatTile(
                    label: "Überfällig",
                    value: "\(summary.overdueTasks)",
                    caption: summary.overdueTasks == 1 ? "Aufgabe wartet" : "Aufgaben warten",
                    systemImage: "exclamationmark.triangle.fill",
                    iconColor: ChartPalette.statusCritical
                )
            } else {
                StatTile(
                    label: "Überfällig",
                    value: "0",
                    caption: "Alles im Plan",
                    systemImage: "checkmark.circle.fill",
                    iconColor: ChartPalette.statusGood
                )
            }
            StatTile(
                label: "Nächste 7 Tage",
                value: "\(summary.dueToday + summary.dueNext7Days)",
                caption: summary.dueToday > 0 ? "davon \(summary.dueToday) heute" : "Aufgaben und Ereignisse",
                systemImage: "calendar"
            )
            StatTile(
                label: "Erledigt",
                value: "\(summary.completedLast30Days)",
                caption: "letzte 30 Tage",
                systemImage: "checkmark.circle"
            )
            StatTile(
                label: "Pünktlich",
                value: summary.onTimeRate.map { NumberText.percent($0) } ?? "–",
                caption: summary.onTimeRate == nil ? "noch keine Erledigungen" : "letzte 90 Tage",
                systemImage: "clock.badge.checkmark"
            )
            StatTile(
                label: "Ø Verspätung",
                value: summary.averageDelayDays.map { NumberText.days($0) } ?? "–",
                caption: summary.averageDelayDays == nil ? "nichts verspätet" : "wenn verspätet",
                systemImage: "hourglass.bottomhalf.filled"
            )
        }
    }
}

/// Zahlen im deutschen Format.
enum NumberText {
    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)).locale(AppFormat.locale))
    }

    /// „1 Tag“, „2,5 Tage“
    static func days(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == 1 { return "1 Tag" }
        let number = rounded.formatted(.number.precision(.fractionLength(0...1)).locale(AppFormat.locale))
        return "\(number) Tage"
    }
}

// MARK: - Anstehend pro Woche

private struct UpcomingWeeksCard: View {
    let weeks: [WeekBucket]
    let overdueCount: Int
    let now: Date
    let calendar: Calendar

    @State private var selectedLabel: String?
    @State private var showsTable = false

    private struct Column: Identifiable {
        let index: Int
        let bucket: WeekBucket
        let label: String
        var id: String { label }
        var total: Int { bucket.tasks + bucket.events }
    }

    private var columns: [Column] {
        weeks.enumerated().map { index, bucket in
            Column(index: index, bucket: bucket, label: Self.axisLabel(bucket.weekStart, calendar: calendar))
        }
    }

    private var total: Int { weeks.reduce(0) { $0 + $1.tasks + $1.events } }
    private var maxTotal: Int { weeks.map { $0.tasks + $0.events }.max() ?? 0 }
    private var ticks: [Int] { ChartAxis.integerTicks(maxValue: maxTotal) }

    var body: some View {
        ChartCard("Anstehend", subtitle: "Termine pro Woche, inklusive Wiederholungen") {
            if total == 0 {
                emptyText("In den nächsten \(StatisticsSnapshot.weekCount) Wochen steht nichts an.")
            } else {
                HStack(spacing: 16) {
                    ChartLegendItem(color: ChartPalette.series1, label: "Aufgaben")
                    ChartLegendItem(color: ChartPalette.series2, label: "Ereignisse")
                }
                readout
                chart
                    .frame(height: 190)
                if overdueCount > 0 {
                    Label(
                        overdueCount == 1
                            ? "1 überfällige Aufgabe ist nicht enthalten."
                            : "\(overdueCount) überfällige Aufgaben sind nicht enthalten.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                TableDisclosure(isExpanded: $showsTable) {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                        GridRow {
                            Text("Woche")
                            Text("Aufgaben").gridColumnAlignment(.trailing)
                            Text("Ereignisse").gridColumnAlignment(.trailing)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        ForEach(columns) { column in
                            GridRow {
                                Text(weekTitle(column))
                                Text("\(column.bucket.tasks)").monospacedDigit()
                                Text("\(column.bucket.events)").monospacedDigit()
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var readout: some View {
        let selected = columns.first { $0.label == selectedLabel }
        return VStack(alignment: .leading, spacing: 2) {
            if let selected {
                Text(weekTitle(selected))
                    .font(.subheadline.weight(.semibold))
                Text("\(countText(selected.bucket.tasks, one: "Aufgabe", many: "Aufgaben")) · \(countText(selected.bucket.events, one: "Ereignis", many: "Ereignisse"))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(total == 1 ? "1 Termin in \(StatisticsSnapshot.weekCount) Wochen" : "\(total) Termine in \(StatisticsSnapshot.weekCount) Wochen")
                    .font(.subheadline.weight(.semibold))
                Text("Tippe auf eine Woche für Details.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(nil, value: selectedLabel)
    }

    private var chart: some View {
        Chart {
            ForEach(columns) { column in
                marks(for: column)
            }
            RuleMark(y: .value("Null", 0))
                .foregroundStyle(ChartPalette.baseline)
                .lineStyle(StrokeStyle(lineWidth: 1))
        }
        .chartXScale(domain: columns.map(\.label))
        .chartYScale(domain: 0...(ticks.last ?? 1))
        .chartYAxis {
            AxisMarks(position: .leading, values: ticks) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                    .foregroundStyle(ChartPalette.grid)
                AxisValueLabel()
            }
        }
        .chartXAxis {
            // Jede zweite Woche beschriften, damit nichts überlappt.
            AxisMarks(values: columns.filter { $0.index.isMultiple(of: 2) }.map(\.label)) { _ in
                AxisValueLabel()
            }
        }
        .chartXSelection(value: $selectedLabel)
        .sensoryFeedback(.selection, trigger: selectedLabel)
    }

    @ChartContentBuilder
    private func marks(for column: Column) -> some ChartContent {
        let tasks = column.bucket.tasks
        let events = column.bucket.events
        let isDimmed = selectedLabel != nil && selectedLabel != column.label
        if tasks > 0 {
            BarMark(
                x: .value("Woche", column.label),
                yStart: .value("Von", 0),
                yEnd: .value("Bis", tasks),
                width: .fixed(18)
            )
            .foregroundStyle(ChartPalette.series1)
            .clipShape(BarSegmentShape(roundedTop: events == 0, gapTop: events > 0 ? 1 : 0, gapBottom: 0))
            .opacity(isDimmed ? 0.35 : 1)
            .accessibilityLabel(weekTitle(column))
            .accessibilityValue(countText(tasks, one: "Aufgabe", many: "Aufgaben"))
        }
        if events > 0 {
            BarMark(
                x: .value("Woche", column.label),
                yStart: .value("Von", tasks),
                yEnd: .value("Bis", tasks + events),
                width: .fixed(18)
            )
            .foregroundStyle(ChartPalette.series2)
            .clipShape(BarSegmentShape(roundedTop: true, gapTop: 0, gapBottom: tasks > 0 ? 1 : 0))
            .opacity(isDimmed ? 0.35 : 1)
            .accessibilityLabel(weekTitle(column))
            .accessibilityValue(countText(events, one: "Ereignis", many: "Ereignisse"))
        }
    }

    private func weekTitle(_ column: Column) -> String {
        switch column.index {
        case 0: return "Diese Woche (ab heute)"
        case 1: return "Nächste Woche"
        default: return "Woche ab \(AppFormat.dates.short(column.bucket.weekStart))"
        }
    }

    /// „7.12.“
    static func axisLabel(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.day, .month], from: date)
        return "\(parts.day ?? 0).\(parts.month ?? 0)."
    }
}

// MARK: - Erledigungen pro Monat

private struct CompletionsCard: View {
    let months: [MonthBucket]
    let calendar: Calendar

    @State private var selectedLabel: String?
    @State private var showsTable = false

    private struct Column: Identifiable {
        let bucket: MonthBucket
        let label: String
        let title: String
        var id: String { label }
    }

    private var columns: [Column] {
        let short = Date.FormatStyle(locale: AppFormat.locale, calendar: calendar).month(.abbreviated)
        return months.map { bucket in
            Column(bucket: bucket, label: bucket.monthStart.formatted(short), title: AppFormat.monthTitle(bucket.monthStart))
        }
    }

    private var total: Int { months.reduce(0) { $0 + $1.onTime + $1.late } }
    private var lateTotal: Int { months.reduce(0) { $0 + $1.late } }
    private var ticks: [Int] { ChartAxis.integerTicks(maxValue: months.map { $0.onTime + $0.late }.max() ?? 0) }

    var body: some View {
        ChartCard("Erledigungen", subtitle: "Pro Monat, pünktlich oder verspätet") {
            if total == 0 {
                emptyText("In den letzten \(StatisticsSnapshot.monthCount) Monaten wurde noch nichts erledigt.")
            } else {
                HStack(spacing: 16) {
                    ChartLegendItem(color: ChartPalette.statusGood, label: "Pünktlich", systemImage: "checkmark.circle.fill")
                    ChartLegendItem(color: ChartPalette.statusWarning, label: "Verspätet", systemImage: "clock.badge.exclamationmark.fill")
                }
                readout
                chart
                    .frame(height: 190)
                TableDisclosure(isExpanded: $showsTable) {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                        GridRow {
                            Text("Monat")
                            Text("Pünktlich").gridColumnAlignment(.trailing)
                            Text("Verspätet").gridColumnAlignment(.trailing)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        ForEach(columns) { column in
                            GridRow {
                                Text(column.title)
                                Text("\(column.bucket.onTime)").monospacedDigit()
                                Text("\(column.bucket.late)").monospacedDigit()
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var readout: some View {
        let selected = columns.first { $0.label == selectedLabel }
        return VStack(alignment: .leading, spacing: 2) {
            if let selected {
                Text(selected.title)
                    .font(.subheadline.weight(.semibold))
                Text("\(selected.bucket.onTime) pünktlich · \(selected.bucket.late) verspätet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(total == 1 ? "1 Erledigung" : "\(total) Erledigungen")
                    .font(.subheadline.weight(.semibold))
                Text(lateTotal == 0 ? "Alle pünktlich" : "davon \(lateTotal) verspätet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var chart: some View {
        Chart {
            ForEach(columns) { column in
                marks(for: column)
            }
            RuleMark(y: .value("Null", 0))
                .foregroundStyle(ChartPalette.baseline)
                .lineStyle(StrokeStyle(lineWidth: 1))
        }
        .chartXScale(domain: columns.map(\.label))
        .chartYScale(domain: 0...(ticks.last ?? 1))
        .chartYAxis {
            AxisMarks(position: .leading, values: ticks) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                    .foregroundStyle(ChartPalette.grid)
                AxisValueLabel()
            }
        }
        .chartXAxis {
            AxisMarks(values: columns.map(\.label)) { _ in
                AxisValueLabel()
            }
        }
        .chartXSelection(value: $selectedLabel)
        .sensoryFeedback(.selection, trigger: selectedLabel)
    }

    @ChartContentBuilder
    private func marks(for column: Column) -> some ChartContent {
        let onTime = column.bucket.onTime
        let late = column.bucket.late
        let isDimmed = selectedLabel != nil && selectedLabel != column.label
        if onTime > 0 {
            BarMark(
                x: .value("Monat", column.label),
                yStart: .value("Von", 0),
                yEnd: .value("Bis", onTime),
                width: .fixed(22)
            )
            .foregroundStyle(ChartPalette.statusGood)
            .clipShape(BarSegmentShape(roundedTop: late == 0, gapTop: late > 0 ? 1 : 0, gapBottom: 0))
            .opacity(isDimmed ? 0.35 : 1)
            .accessibilityLabel(column.title)
            .accessibilityValue("\(onTime) pünktlich")
        }
        if late > 0 {
            BarMark(
                x: .value("Monat", column.label),
                yStart: .value("Von", onTime),
                yEnd: .value("Bis", onTime + late),
                width: .fixed(22)
            )
            .foregroundStyle(ChartPalette.statusWarning)
            .clipShape(BarSegmentShape(roundedTop: true, gapTop: 0, gapBottom: onTime > 0 ? 1 : 0))
            .opacity(isDimmed ? 0.35 : 1)
            .accessibilityLabel(column.title)
            .accessibilityValue("\(late) verspätet")
        }
    }
}

// MARK: - Kategorien

private struct CategoryCard: View {
    let shares: [CategoryShare]
    let categories: [ItemCategory]

    private struct Row: Identifiable {
        let id: String
        let name: String
        let symbol: String
        let colorHex: String
        let count: Int
    }

    private static let visibleCount = 6

    private var rows: [Row] {
        let byID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [Row] = shares.prefix(Self.visibleCount).map { share in
            if let id = share.categoryID, let category = byID[id] {
                return Row(id: share.id, name: category.name, symbol: category.symbolName, colorHex: category.colorHex, count: share.count)
            }
            return Row(id: share.id, name: "Ohne Kategorie", symbol: "tray", colorHex: "#8E8E93", count: share.count)
        }
        let rest = shares.dropFirst(Self.visibleCount)
        if !rest.isEmpty {
            let restCount = rest.reduce(0) { $0 + $1.count }
            let name = rest.count == 1 ? "1 weitere Kategorie" : "\(rest.count) weitere Kategorien"
            result.append(Row(id: "rest", name: name, symbol: "ellipsis.circle", colorHex: "#8E8E93", count: restCount))
        }
        return result
    }

    var body: some View {
        ChartCard("Nach Kategorie", subtitle: "Offene Aufgaben und kommende Ereignisse") {
            let visibleRows = rows
            if visibleRows.isEmpty {
                emptyText("Keine offenen Einträge.")
            } else {
                let maxCount = max(1, visibleRows.map(\.count).max() ?? 1)
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(visibleRows) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            Label {
                                Text(row.name)
                                    .lineLimit(1)
                            } icon: {
                                Image(systemName: row.symbol)
                                    .foregroundStyle(Color(hex: row.colorHex))
                            }
                            .font(.subheadline)
                            HorizontalValueBar(fraction: Double(row.count) / Double(maxCount), value: row.count)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(row.name)
                        .accessibilityValue(row.count == 1 ? "1 Eintrag" : "\(row.count) Einträge")
                    }
                }
            }
        }
    }
}

/// Waagerechter Balken mit Wert an der Spitze: eckig an der Grundlinie, 4 pt rund am Datenende.
private struct HorizontalValueBar: View {
    let fraction: Double
    let value: Int

    var body: some View {
        GeometryReader { proxy in
            let labelSpace: CGFloat = 36
            let width = max(4, (proxy.size.width - labelSpace) * min(1, max(0, fraction)))
            HStack(spacing: 6) {
                UnevenRoundedRectangle(
                    cornerRadii: RectangleCornerRadii(topLeading: 0, bottomLeading: 0, bottomTrailing: 4, topTrailing: 4),
                    style: .continuous
                )
                .fill(ChartPalette.series1)
                .frame(width: width)
                Text("\(value)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .frame(height: 14)
    }
}

// MARK: - Oft verspätet

private struct LateItemsCard: View {
    let late: [LateItem]
    let items: [CountdownItem]

    var body: some View {
        ChartCard("Oft verspätet", subtitle: "Aufgaben mit mindestens zwei Erledigungen") {
            if late.isEmpty {
                Label("Keine Aufgabe fällt durch Verspätungen auf.", systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .symbolRenderingMode(.multicolor)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(late.enumerated()), id: \.element.id) { index, entry in
                        if index > 0 {
                            Divider().padding(.leading, 44)
                        }
                        NavigationLink(value: Route.item(entry.id)) {
                            row(entry)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func row(_ entry: LateItem) -> some View {
        let item = items.first { $0.id == entry.id }
        return HStack(spacing: 12) {
            ItemIcon(symbol: item?.symbolName ?? "checklist", colorHex: item?.displayColorHex ?? ColorPalette.brandHex, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .foregroundStyle(ChartPalette.statusWarning)
                    Text("\(entry.lateCount) von \(entry.totalCount) verspätet · Ø \(NumberText.days(entry.averageDelayDays))")
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

// MARK: - Bausteine

/// Tabellenansicht zu jedem Diagramm (barrierefrei, exakte Werte).
private struct TableDisclosure<Content: View>: View {
    @Binding var isExpanded: Bool
    @ViewBuilder let content: Content

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            content
                .padding(.top, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Label("Als Tabelle", systemImage: "tablecells")
                .font(.subheadline)
        }
    }
}

private func emptyText(_ text: String) -> some View {
    Text(text)
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
}

private func countText(_ count: Int, one: String, many: String) -> String {
    count == 1 ? "1 \(one)" : "\(count) \(many)"
}
