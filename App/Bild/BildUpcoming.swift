#if DEBUG
// Nur im Zweig für die Store-Bilder: Kopie aus Widgets/UpcomingWidget.swift, damit die App ihre Widgets selbst zeigen kann.
import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct UpcomingEntry: TimelineEntry {
    let date: Date
    let title: String
    let items: [WidgetItem]
    let style: CountdownStyle
    let isAvailable: Bool
    var relevance: TimelineEntryRelevance?
}

struct UpcomingProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> UpcomingEntry {
        LanguageChoice.apply()
        return UpcomingEntry(
            date: .now, title: L("Anstehend", "Coming up"),
            items: WidgetData.placeholderList(), style: .days, isAvailable: true
        )
    }

    func snapshot(for configuration: UpcomingWidgetIntent, in context: Context) async -> UpcomingEntry {
        let snapshot = WidgetData.snapshot()
        if context.isPreview && snapshot.items.isEmpty {
            return placeholder(in: context)
        }
        return entry(for: configuration, at: .now, snapshot: snapshot)
    }

    func timeline(for configuration: UpcomingWidgetIntent, in context: Context) async -> Timeline<UpcomingEntry> {
        let now = Date.now
        let snapshot = WidgetData.snapshot()
        let relevant = items(for: configuration, at: now, snapshot: snapshot)
        let entries = WidgetData.entryDates(for: relevant, now: now).map {
            entry(for: configuration, at: $0, snapshot: snapshot)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func items(for configuration: UpcomingWidgetIntent, at date: Date, snapshot: WidgetSnapshot) -> [WidgetItem] {
        snapshot.upcoming(
            now: date,
            calendar: WidgetData.calendar,
            categoryID: configuration.category?.id,
            filter: configuration.kind.coreFilter
        )
    }

    private func entry(for configuration: UpcomingWidgetIntent, at date: Date, snapshot: WidgetSnapshot) -> UpcomingEntry {
        let category = snapshot.category(for: configuration.category?.id)
        let title: String
        switch (category, configuration.kind) {
        case (let category?, _): title = category.name
        case (nil, .tasks): title = L("Aufgaben", "Tasks")
        case (nil, .events): title = L("Ereignisse", "Events")
        case (nil, .all): title = L("Anstehend", "Coming up")
        }
        let list = items(for: configuration, at: date, snapshot: snapshot)
        return UpcomingEntry(
            date: date,
            title: title,
            // Eine Aufgabe ohne Termin ist immer dabei, sonst verdrängen viele Kalendertermine sie ganz.
            items: WidgetListPlanner.arranged(list, now: date, calendar: WidgetData.calendar, undated: 1),
            style: snapshot.countdownStyle,
            isAvailable: AppGroup.isAvailable,
            relevance: WidgetData.relevance(for: list.first, now: date)
        )
    }
}

// MARK: - Widget

struct UpcomingWidget: Widget {
    static let kind = "UpcomingWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: UpcomingWidgetIntent.self, provider: UpcomingProvider()) { entry in
            UpcomingWidgetView(entry: entry)
        }
        .configurationDisplayName("Anstehend")
        .description("Die nächsten Einträge als Liste, auf Wunsch nur eine Liste, nur Aufgaben oder nur Ereignisse.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

struct UpcomingWidgetView: View {
    @Environment(\.bildFamilie) private var family
    let entry: UpcomingEntry

    var body: some View {
        let _ = LanguageChoice.apply()
        content
            .widgetURL(entry.isAvailable && entry.items.isEmpty ? WidgetLinks.newItem : WidgetLinks.overview)
            .widgetStyle()
    }

    @ViewBuilder
    private var content: some View {
        if !entry.isAvailable {
            WidgetMessageView(reason: .unavailable)
        } else if family == .accessoryRectangular {
            RectangularListView(entry: entry)
        } else if entry.items.isEmpty {
            WidgetMessageView(reason: .empty)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                WidgetHeader(title: entry.title, detail: detail)
                switch family {
                case .systemLarge: LargeList(entry: entry)
                case .systemMedium: MediumList(entry: entry)
                default: SmallList(entry: entry)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var detail: String {
        switch family {
        case .systemLarge: return AppFormat.fullDay(entry.date, now: entry.date)
        case .systemMedium: return L("\(entry.items.count) offen", "\(entry.items.count) open")
        default: return "\(entry.items.count)"
        }
    }
}

// MARK: - Listen
//
// Wie ein Terminblatt: links wann, in der Mitte was, rechts wie lange noch. Alle Zeilen einer Größe sind gleich
// hoch. Wie viele hineinpassen, ergibt sich aus der Höhe des Widgets und der eingestellten Schriftgröße.

private struct LargeList: View {
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 27
    /// Trennlinie mit Luft darüber und darunter.
    private let gap: CGFloat = 13

    var body: some View {
        GeometryReader { proxy in
            let groups = WidgetListPlanner.fitting(
                WidgetListPlanner.groups(entry.items, now: entry.date, calendar: WidgetData.calendar, undated: undatedRows(in: proxy.size.height)),
                height: proxy.size.height, header: gap, row: rowHeight
            )
            let rowSize = height(for: groups, in: proxy.size.height)
            VStack(spacing: 0) {
                ForEach(groups) { group in
                    WidgetRule().frame(height: gap)
                    ForEach(group.items) { item in
                        WidgetListRow(info: CountdownInfo(item: item, now: entry.date, style: entry.style), height: rowSize)
                    }
                }
            }
        }
        .padding(.top, 2)
    }

    /// Drei Zeilen für Aufgaben ohne Termin, mehr nur, wenn die Termine das Widget nicht füllen.
    private func undatedRows(in total: CGFloat) -> Int {
        let dated = entry.items.filter(\.schedule.hasDueDate).count
        return max(3, Int(total / rowHeight) - dated - 4)
    }

    /// Zeilen wachsen ein wenig, damit unten kein Loch bleibt.
    private func height(for groups: [WidgetGroup], in total: CGFloat) -> CGFloat {
        let rows = CGFloat(groups.reduce(0) { $0 + $1.items.count })
        guard rows > 0 else { return rowHeight }
        return min(rowHeight * 1.2, (total - CGFloat(groups.count) * gap) / rows)
    }
}

private struct MediumList: View {
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 23
    /// Mit Tag und Uhrzeit in zwei Zeilen untereinander. Enger wäre nicht zu sehen, was zusammengehört.
    @ScaledMetric(relativeTo: .subheadline) private var stackedHeight: CGFloat = 26

    var body: some View {
        VStack(spacing: 0) {
            WidgetRule().padding(.top, 6)
            GeometryReader { proxy in
                let infos = entry.items.prefix(4).map { CountdownInfo(item: $0, now: entry.date, style: entry.style) }
                let row = zip(infos, infos.dropFirst()).contains { $0.when.isStacked && $1.when.isStacked } ? stackedHeight : rowHeight
                let count = max(1, min(infos.count, Int(proxy.size.height / row)))
                VStack(spacing: 0) {
                    ForEach(infos.prefix(count), id: \.item.id) { info in
                        WidgetListRow(info: info, height: min(row * 1.2, proxy.size.height / CGFloat(max(3, count))))
                    }
                }
            }
            .padding(.top, 4)
        }
    }
}

/// Zeile für mittlere und große Widgets.
private struct WidgetListRow: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    let height: CGFloat
    @ScaledMetric(relativeTo: .subheadline) private var markSize: CGFloat = 16
    /// Feste Breite, damit Kreise und Titel untereinander stehen.
    @ScaledMetric(relativeTo: .caption) private var whenWidth: CGFloat = 48

    var body: some View {
        HStack(spacing: 7) {
            WhenColumn(when: info.when, isOverdue: info.state == .overdue)
                .frame(width: whenWidth, alignment: .leading)
            WidgetMark(item: info.item, size: markSize)
            Link(destination: AppFormat.url(for: info.item.id)) {
                HStack(spacing: 8) {
                    Text(info.item.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.ink)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    WidgetValue(info: info)
                        .fixedSize()
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .contain)
    }
}

/// Tag grau, Uhrzeit dunkel. Hat ein Eintrag beides, steht die Uhrzeit unter dem Tag.
private struct WhenColumn: View {
    @Environment(\.theme) private var theme
    let when: WhenText
    let isOverdue: Bool
    /// Wächst im selben Verhältnis wie die Zeilenhöhe.
    @ScaledMetric(relativeTo: .subheadline) private var stackedSize: CGFloat = 11

    var body: some View {
        VStack(alignment: .leading, spacing: -1.5) {
            if let day = when.day {
                Text(day)
                    .font(when.isStacked ? .system(size: stackedSize) : .caption)
                    .foregroundStyle(isOverdue ? theme.over : theme.ink2)
            }
            if let time = when.time {
                Text(time)
                    .font(when.isStacked ? .system(size: stackedSize, weight: .medium) : .caption.weight(.medium))
                    .foregroundStyle(isOverdue ? theme.over : theme.ink)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }
}

/// Kleines Widget: Balken in der Farbe der Liste, Titel, darunter wie lange noch.
private struct SmallList: View {
    @Environment(\.theme) private var theme
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .footnote) private var rowHeight: CGFloat = 32

    var body: some View {
        VStack(spacing: 0) {
            WidgetRule().padding(.top, 6)
            GeometryReader { proxy in
                let count = max(1, min(entry.items.count, 3, Int(proxy.size.height / rowHeight)))
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(entry.items.prefix(count)) { item in
                        row(CountdownInfo(item: item, now: entry.date, style: entry.style))
                            .frame(height: min(rowHeight * 1.15, proxy.size.height / CGFloat(max(count, 3))))
                    }
                }
            }
            .padding(.top, 3)
        }
    }

    private func row(_ info: CountdownInfo) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color.list(info.item.colorHex))
                .frame(width: 3)
                .padding(.vertical, 3)
                .widgetAccentable()
            VStack(alignment: .leading, spacing: 0) {
                Text(info.item.title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                Text(info.line)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(lineColor(info.state))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func lineColor(_ state: DueState) -> Color {
        switch state {
        case .overdue: return theme.over
        case .today: return theme.accent
        default: return theme.ink2
        }
    }
}

/// Sperrbildschirm: bis zu drei Einträge in Kurzform.
private struct RectangularListView: View {
    let entry: UpcomingEntry

    var body: some View {
        if entry.items.isEmpty {
            WidgetMessageView(reason: .empty)
        } else {
            VStack(alignment: .leading, spacing: 1) {
                ForEach(entry.items.prefix(3)) { item in
                    let info = CountdownInfo(item: item, now: entry.date, style: entry.style)
                    HStack(spacing: 4) {
                        Image(systemName: info.item.symbolName)
                            .font(.caption)
                            .frame(width: 14)
                            .widgetAccentable()
                        Text(info.item.title)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        if info.state != .unscheduled {
                            Text(info.glance)
                                .fontWeight(.semibold)
                                .lineLimit(1)
                                .layoutPriority(1)
                        }
                    }
                    .font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
#endif
