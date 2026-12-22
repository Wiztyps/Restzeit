import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// „Ablaufende Zeit“: Eine Sanduhr läuft aus, darunter zählen Stunden, Minuten und Sekunden live herunter.
// Der Zähler läuft in iOS selbst weiter. Den Sand zeichnet jeder Timeline-Eintrag neu, etwa alle zwei Stunden.

// MARK: - Timeline

struct RunningTimeEntry: TimelineEntry {
    enum Content {
        /// Läuft noch: Zeitpunkt, auf den gezählt wird, und Rest im oberen Glas (1 = voll).
        case running(WidgetItem, target: Date, level: Double)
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
        if case .running(_, let target, _) = first.content {
            dates = RunningTimePlanner.refreshDates(now: now, due: target)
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

    private func entry(for item: WidgetItem, at date: Date, style: CountdownStyle) -> RunningTimeEntry {
        let calendar = WidgetData.calendar
        let content: RunningTimeEntry.Content
        if !item.schedule.hasDueDate {
            content = .undated(item)
        } else if let target = RunningTimePlanner.target(for: item.schedule, now: date, calendar: calendar), target > date {
            content = .running(item, target: target, level: RunningTimePlanner.remaining(schedule: item.schedule, now: date, calendar: calendar))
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
        .description("Eine Sanduhr läuft aus, die Stunden zählen live herunter.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        // Im mittleren Widget reicht das Feld mit der Sanduhr bis an den Rand.
        .contentMarginsDisabled()
    }
}

struct RunningTimeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var margins
    let entry: RunningTimeEntry

    var body: some View {
        let _ = LanguageChoice.apply()
        content
            .widgetURL(link)
            .widgetStyle(.main)
    }

    private var link: URL {
        switch entry.content {
        case .running(let item, _, _), .finished(let item), .undated(let item): return AppFormat.url(for: item.id)
        case .message(.empty): return WidgetLinks.newItem
        case .message: return WidgetLinks.overview
        }
    }

    @ViewBuilder
    private var content: some View {
        switch entry.content {
        case .message(let reason):
            WidgetMessageView(reason: reason, onMain: true)
                .padding(margins)
        case .running(let item, let target, let level):
            layout(RunningTimeState(item: item, now: entry.date, style: entry.style, target: target, level: level))
        case .finished(let item), .undated(let item):
            layout(RunningTimeState(item: item, now: entry.date, style: entry.style, target: nil, level: 0))
        }
    }

    @ViewBuilder
    private func layout(_ state: RunningTimeState) -> some View {
        switch family {
        case .accessoryCircular: CircularCountdownView(info: state.info)
        case .accessoryRectangular: RunningLockScreenView(state: state)
        case .accessoryInline: Label("\(state.info.item.title) · \(state.info.shortText)", systemImage: "hourglass")
        case .systemMedium: RunningMediumView(state: state, margins: margins)
        case .systemLarge: RunningLargeView(state: state).padding(margins)
        default: RunningSmallView(state: state).padding(margins)
        }
    }
}

/// Alles, was die Ansichten brauchen.
private struct RunningTimeState {
    let info: CountdownInfo
    /// `nil`, wenn die Zeit um ist oder der Eintrag keinen Termin hat.
    let target: Date?
    let level: Double

    init(item: WidgetItem, now: Date, style: CountdownStyle, target: Date?, level: Double) {
        info = CountdownInfo(item: item, now: now, style: style)
        self.target = target
        self.level = level
    }

    /// Ganze Tage und Ende des laufenden Tagesabschnitts.
    var split: (days: Int, dayEnd: Date)? {
        target.flatMap { RunningTimePlanner.split(now: info.now, due: $0) }
    }

    /// „So., 3. Januar“ bzw. mit Uhrzeit.
    var date: String { info.dateText }
}

// MARK: - Teile

/// Sanduhr in den Farben des Themas. Einfarbig getönte Widgets bekommen Abstufungen von Weiß.
private struct WidgetHourglass: View {
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.theme) private var theme
    let level: Double
    /// Farbe des leeren Glases, passend zur Fläche dahinter.
    var glass: Color?

    var body: some View {
        if mode == .fullColor {
            HourglassView(level: level, frameColor: theme.onMain, glassColor: glass ?? theme.main2, sandColor: theme.sand)
        } else {
            HourglassView(level: level, frameColor: .white, glassColor: .white.opacity(0.14), sandColor: .white.opacity(0.65))
                .widgetAccentable()
        }
    }
}

/// „12 Tage“ und darunter oder daneben die laufende Uhr.
private struct RunningClock: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState
    let size: CGFloat
    var isInline = false

    var body: some View {
        if let split = state.split {
            if split.days == 0 {
                // Letzter Tag: Die Uhr selbst ist die Hauptsache.
                timer(until: split.dayEnd)
                    .font(.system(size: size * 0.78, weight: .bold))
                    .foregroundStyle(theme.sand)
            } else if isInline {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    days(split.days)
                        .layoutPriority(1)
                    timer(until: split.dayEnd)
                        .font(.headline)
                        .foregroundStyle(theme.sand)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    days(split.days)
                    timer(until: split.dayEnd)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.sand)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Text(state.info.state == .unscheduled ? AppText.noDate : state.info.shortText)
                    .font(.system(size: size * 0.6, weight: .bold))
                    .foregroundStyle(theme.onMain)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if state.info.state == .overdue {
                    Text(L("Zeit ist um", "Time is up"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.sand)
                }
            }
        }
    }

    private func days(_ count: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("\(count)")
                .font(.system(size: size, weight: .bold))
                .monospacedDigit()
            Text(AppText.unit(.day, count: count))
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(theme.onMain)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func timer(until end: Date) -> some View {
        Text(timerInterval: state.info.now...end, countsDown: true)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Feld hinter der Sanduhr bzw. Leiste. In getönten Widgets durchscheinend, sonst wäre es eine weiße Fläche.
private struct PanelColor: View {
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.theme) private var theme

    var body: some View {
        Rectangle().fill(mode == .fullColor ? theme.main2 : Color.white.opacity(0.12))
    }
}

private struct RunningBar: View {
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.theme) private var theme
    let level: Double

    var body: some View {
        WidgetBar(fraction: level, color: theme.sand, track: mode == .fullColor ? theme.main2 : .white.opacity(0.2))
    }
}

// MARK: - Größen

private struct RunningSmallView: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 6) {
                Text(state.info.item.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.onMain)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                WidgetHourglass(level: state.level)
                    .frame(height: 54)
            }
            Spacer(minLength: 2)
            RunningClock(state: state, size: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct RunningMediumView: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState
    let margins: EdgeInsets

    var body: some View {
        HStack(spacing: 0) {
            ZStack {
                PanelColor()
                WidgetHourglass(level: state.level, glass: theme.main)
                    .frame(height: 94)
            }
            .frame(width: 112)
            VStack(alignment: .leading, spacing: 1) {
                Text(state.info.item.title)
                    .font(.headline)
                    .foregroundStyle(theme.onMain)
                    .lineLimit(2)
                if !state.date.isEmpty {
                    Text(state.date)
                        .font(.footnote)
                        .foregroundStyle(theme.onMain.opacity(0.88))
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                RunningClock(state: state, size: 42, isInline: true)
                RunningBar(level: state.level)
                    .padding(.top, 5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(EdgeInsets(top: margins.top, leading: 18, bottom: margins.bottom, trailing: margins.trailing))
        }
    }
}

private struct RunningLargeView: View {
    @Environment(\.theme) private var theme
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.info.item.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(theme.onMain)
                .lineLimit(2)
            if !state.date.isEmpty {
                Text(state.date)
                    .font(.subheadline)
                    .foregroundStyle(theme.onMain.opacity(0.88))
                    .lineLimit(1)
            }
            WidgetHourglass(level: state.level)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 10)
            RunningClock(state: state, size: 52, isInline: true)
            RunningBar(level: state.level)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Sperrbildschirm: Titel, laufende Uhr und eine Leiste, die kürzer wird.
private struct RunningLockScreenView: View {
    let state: RunningTimeState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.info.item.title)
                .font(.headline)
                .lineLimit(1)
                .widgetAccentable()
            if let split = state.split {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if split.days > 0 {
                        Text("\(split.days) \(AppText.unit(.day, count: split.days))")
                            .fontWeight(.semibold)
                            .fixedSize()
                    }
                    Text(timerInterval: state.info.now...split.dayEnd, countsDown: true)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .monospacedDigit()
                .lineLimit(1)
                WidgetBar(fraction: state.level, color: .white, track: .white.opacity(0.28), height: 5)
                    .padding(.top, 2)
            } else {
                Text(state.info.phrase)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
