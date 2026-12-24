#if DEBUG
// Nur im Zweig für die Store-Bilder: Kopie aus Widgets/RunningTimeWidget.swift, damit die App ihre Widgets selbst zeigen kann.
import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// „Ablaufende Zeit“: Die Tage stehen als Striche auf einer Skala, im großen Widget als Kalenderblatt. Vergangenes
// verblasst, daneben zählen Stunden, Minuten und Sekunden live herunter. Die Uhr läuft in iOS selbst weiter, ein
// neuer Timeline-Eintrag kommt nur, wenn ein Strich wechselt.

// MARK: - Timeline

struct RunningTimeEntry: TimelineEntry {
    enum Content {
        /// Läuft noch: Zeitpunkt, auf den gezählt wird.
        case running(WidgetItem, target: Date)
        /// Zeit ist um (überfällig, heute oder vorbei).
        case finished(WidgetItem)
        /// Gewählter Eintrag hat keinen Termin.
        case undated(WidgetItem)
        case message(WidgetMessageView.Reason)
    }

    let date: Date
    let content: Content
    let style: CountdownStyle
    var relevance: TimelineEntryRelevance?
}

struct RunningTimeProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RunningTimeEntry {
        LanguageChoice.apply()
        return entry(for: WidgetData.placeholderItem(), at: .now, style: .days)
    }

    func snapshot(for configuration: RunningTimeWidgetIntent, in context: Context) async -> RunningTimeEntry {
        let snapshot = WidgetData.snapshot()
        if context.isPreview && snapshot.items.isEmpty {
            return placeholder(in: context)
        }
        return entry(for: configuration, at: .now, snapshot: snapshot)
    }

    func timeline(for configuration: RunningTimeWidgetIntent, in context: Context) async -> Timeline<RunningTimeEntry> {
        let now = Date.now
        let snapshot = WidgetData.snapshot()
        let first = entry(for: configuration, at: now, snapshot: snapshot)
        var dates = [now]
        if case .running(_, let target) = first.content {
            dates = RunningTimePlanner.refreshDates(now: now, due: target, calendar: WidgetData.calendar)
        } else if case .finished(let item) = first.content {
            dates = WidgetData.entryDates(for: [item], now: now)
        }
        let entries = [first] + dates.dropFirst().map { entry(for: configuration, at: $0, snapshot: snapshot) }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func entry(for configuration: RunningTimeWidgetIntent, at date: Date, snapshot: WidgetSnapshot) -> RunningTimeEntry {
        let style = snapshot.countdownStyle
        guard AppGroup.isAvailable else {
            return RunningTimeEntry(date: date, content: .message(.unavailable), style: style)
        }
        if let selected = configuration.item {
            guard let item = snapshot.items.first(where: { $0.id == selected.id }) else {
                return RunningTimeEntry(date: date, content: .message(.missing), style: style)
            }
            return entry(for: item, at: date, style: style)
        }
        guard let item = RunningTimePlanner.defaultItem(in: snapshot, now: date, calendar: WidgetData.calendar) else {
            return RunningTimeEntry(date: date, content: .message(.empty), style: style)
        }
        return entry(for: item, at: date, style: style)
    }

    func entry(for item: WidgetItem, at date: Date, style: CountdownStyle) -> RunningTimeEntry {
        let calendar = WidgetData.calendar
        let content: RunningTimeEntry.Content
        if !item.schedule.hasDueDate {
            content = .undated(item)
        } else if let target = RunningTimePlanner.target(for: item.schedule, now: date, calendar: calendar), target > date {
            content = .running(item, target: target)
        } else {
            content = .finished(item)
        }
        return RunningTimeEntry(date: date, content: content, style: style, relevance: WidgetData.relevance(for: item, now: date))
    }
}

// MARK: - Widget

struct RunningTimeWidget: Widget {
    static let kind = "RunningTimeWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: RunningTimeWidgetIntent.self, provider: RunningTimeProvider()) { entry in
            RunningTimeWidgetView(entry: entry)
        }
        .configurationDisplayName("Ablaufende Zeit")
        .description("Ein Strich je Tag: Vergangenes verblasst, die Stunden zählen live herunter.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct RunningTimeWidgetView: View {
    @Environment(\.bildFamilie) private var family
    let entry: RunningTimeEntry

    var body: some View {
        let _ = LanguageChoice.apply()
        content
            .widgetURL(link)
            .widgetStyle(.main)
    }

    private var link: URL {
        switch entry.content {
        case .running(let item, _), .finished(let item), .undated(let item): return AppFormat.url(for: item.id)
        case .message(.empty): return WidgetLinks.newItem
        case .message: return WidgetLinks.overview
        }
    }

    @ViewBuilder
    private var content: some View {
        switch entry.content {
        case .message(let reason):
            WidgetMessageView(reason: reason, onMain: true)
        case .running(let item, let target):
            layout(RunningTimeState(item: item, now: entry.date, style: entry.style, target: target))
        case .finished(let item), .undated(let item):
            layout(RunningTimeState(item: item, now: entry.date, style: entry.style, target: nil))
        }
    }

    @ViewBuilder
    private func layout(_ state: RunningTimeState) -> some View {
        switch family {
        case .accessoryCircular: EmptyView()
        case .accessoryRectangular: RunningLockScreenView(state: state)
        case .accessoryInline: Label("\(state.info.item.title) · \(state.info.shortText)", systemImage: "timer")
        case .systemMedium: RunningMediumView(state: state)
        case .systemLarge: RunningLargeView(state: state)
        default: RunningSmallView(state: state)
        }
    }
}

/// Alles, was die Ansichten brauchen.
private struct RunningTimeState {
    let info: CountdownInfo
    /// `nil`, wenn die Zeit um ist oder der Eintrag keinen Termin hat.
    let target: Date?

    init(item: WidgetItem, now: Date, style: CountdownStyle, target: Date?) {
        // Hier läuft die echte Zeit, auch am Wochenende. Arbeitstage zählt das Widget „Countdown“.
        var item = item
        item.workdaysRaw = nil
        info = CountdownInfo(item: item, now: now, style: style)
        self.target = target
    }

    func scale(limit: Int) -> TimeScale {
        RunningTimePlanner.scale(for: info.item.schedule, now: info.now, calendar: WidgetData.calendar, limit: limit)
    }

    var grid: TimeGrid? {
        guard info.state != .unscheduled else { return nil }
        let calendar = WidgetData.calendar
        return TimeGrid(due: info.due, created: info.item.schedule.intervalStart(now: info.now, calendar: calendar), now: info.now, calendar: calendar)
    }

    /// Ganze Tage und Ende des laufenden Tagesabschnitts.
    var split: (days: Int, dayEnd: Date)? {
        target.flatMap { RunningTimePlanner.split(now: info.now, due: $0) }
    }

    /// „So., 3. Januar“ bzw. mit Uhrzeit.
    var date: String { info.dateText }
}

// MARK: - Teile

/// „12 Tage“ und darunter oder rechts daneben die laufende Uhr.
private struct RunningClock: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState
    let size: CGFloat
    var isInline = false

    var body: some View {
        if let split = state.split {
            if split.days == 0 {
                // Letzter Tag: Die Uhr selbst ist die Hauptsache.
                timer(until: split.dayEnd, alignment: .leading)
                    .font(.system(size: size * 0.8, weight: .semibold))
                    .foregroundStyle(theme.onMain)
            } else if isInline {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    days(split.days)
                        .layoutPriority(1)
                    timer(until: split.dayEnd, alignment: .trailing)
                        .font(.system(size: size * 0.48, weight: .medium))
                        .foregroundStyle(theme.onMain)
                }
            } else {
                VStack(alignment: .leading, spacing: -1) {
                    days(split.days)
                    timer(until: split.dayEnd, alignment: .leading)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.onMain.opacity(0.88))
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Text(state.info.state == .unscheduled ? AppText.noDate : state.info.shortText)
                    .font(.system(size: size * 0.6, weight: .semibold))
                    .foregroundStyle(theme.onMain)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if state.info.state == .overdue {
                    Text(L("Zeit ist um", "Time is up"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.signal)
                }
            }
        }
    }

    private func days(_ count: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(verbatim: "\(count)")
                .font(.system(size: size, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(theme.onMain)
            Text(AppText.unit(.day, count: count))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.onMain.opacity(0.78))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func timer(until end: Date, alignment: TextAlignment) -> some View {
        Text(timerInterval: state.info.now...end, countsDown: true)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(alignment)
            .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

/// Skala auf der Farbfläche, der laufende Tag in der Signalfarbe.
private struct RunningScale: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState
    let limit: Int

    var body: some View {
        if state.info.state != .unscheduled {
            TimeScaleView(scale: state.scale(limit: limit), color: theme.onMain, current: theme.signal)
                .widgetAccentable()
        }
    }
}

/// Titel links, Termin rechts.
private struct RunningTitle: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(state.info.item.title)
                .font(.headline)
                .foregroundStyle(theme.onMain)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(state.date)
                .font(.footnote)
                .foregroundStyle(theme.onMain.opacity(0.75))
                .layoutPriority(1)
        }
        .lineLimit(1)
    }
}

/// Kalenderblatt bis zum Termin: Was noch bleibt, ist hinterlegt.
private struct RemainingDays: View {
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.theme) private var theme
    let grid: TimeGrid

    var body: some View {
        VStack(spacing: 4) {
            if grid.unit == .day {
                HStack(spacing: 4) {
                    ForEach(weekdays, id: \.self) { name in
                        Text(name)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(theme.onMain.opacity(0.65))
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            ForEach(grid.rows.indices, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(grid.rows[row].indices, id: \.self) { column in
                        field(grid.rows[row][column])
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var weekdays: [String] {
        let calendar = WidgetData.calendar
        let names = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(names[first...] + names[..<first])
    }

    private func field(_ cell: TimeGrid.Cell) -> some View {
        ZStack {
            background(of: cell)
            if let day = cell.day {
                Text(verbatim: "\(day)")
                    .font(.system(size: 13, weight: cell.state == .due || cell.state == .now ? .bold : .medium))
                    .monospacedDigit()
                    .foregroundStyle(textColor(of: cell))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func background(of cell: TimeGrid.Cell) -> some View {
        let shape = RoundedRectangle(cornerRadius: 5, style: .continuous)
        switch cell.state {
        case .due where mode == .fullColor: shape.fill(theme.onMain)
        // Einfarbig getönt wäre die Zahl auf der vollen Fläche nicht zu sehen.
        case .due: shape.strokeBorder(theme.onMain, lineWidth: 2.5)
        case .now: shape.strokeBorder(theme.signal, lineWidth: 1.5)
        case .ahead: shape.fill(theme.onMain.opacity(0.24))
        case .past where cell.day == nil: shape.fill(theme.onMain.opacity(0.09))
        case .past, .outside: Color.clear
        }
    }

    private func textColor(of cell: TimeGrid.Cell) -> Color {
        switch cell.state {
        case .due where mode == .fullColor: return theme.main
        case .due, .now, .ahead: return theme.onMain
        case .past: return theme.onMain.opacity(0.5)
        case .outside: return theme.onMain.opacity(0.28)
        }
    }
}

// MARK: - Größen

private struct RunningSmallView: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState

    var body: some View {
        // Ein langer Titel bekommt die Zeile des Datums.
        ViewThatFits(in: .vertical) {
            layout(showsDate: !state.date.isEmpty)
            layout(showsDate: false)
        }
    }

    private func layout(showsDate: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(state.info.item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.onMain)
                .lineLimit(2)
            if showsDate {
                Text(state.date)
                    .font(.caption)
                    .foregroundStyle(theme.onMain.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 2)
            RunningClock(state: state, size: 40)
            RunningScale(state: state, limit: 36)
                .frame(height: 15)
                .padding(.top, 7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct RunningMediumView: View {
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunningTitle(state: state)
            Spacer(minLength: 2)
            RunningClock(state: state, size: 48, isInline: true)
            RunningScale(state: state, limit: 60)
                .frame(height: 18)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct RunningLargeView: View {
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RunningTitle(state: state)
            RunningClock(state: state, size: 52, isInline: true)
                .padding(.top, 6)
            if let grid = state.grid {
                RemainingDays(grid: grid)
                    .padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Sperrbildschirm: Titel, laufende Uhr, Skala.
private struct RunningLockScreenView: View {
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.info.item.title)
                .font(.headline)
                .lineLimit(1)
                .widgetAccentable()
            if let split = state.split {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if split.days > 0 {
                        Text(AppText.days(split.days))
                            .fixedSize()
                    }
                    Text(timerInterval: state.info.now...split.dayEnd, countsDown: true)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .monospacedDigit()
                .lineLimit(1)
                TimeScaleView(scale: state.scale(limit: 36), color: .white)
                    .frame(height: 13)
                    .padding(.top, 3)
            } else {
                Text(state.info.phrase)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
#endif
