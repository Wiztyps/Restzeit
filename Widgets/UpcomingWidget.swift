import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct UpcomingEntry: TimelineEntry {
    let date: Date
    let title: String
    let symbol: String
    let items: [WidgetItem]
    let style: CountdownStyle
    let isAvailable: Bool
    var relevance: TimelineEntryRelevance?
}

struct UpcomingProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> UpcomingEntry {
        LanguageChoice.apply()
        return UpcomingEntry(
            date: .now, title: L("Anstehend", "Coming up"), symbol: "hourglass",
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
            symbol: category?.symbolName ?? "hourglass",
            items: list,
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
    @Environment(\.widgetFamily) private var family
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
                WidgetHeader(title: entry.title, symbol: entry.symbol, detail: detail)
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
        case .systemLarge: return AppFormat.fullDay(entry.date)
        case .systemMedium: return L("\(entry.items.count) offen", "\(entry.items.count) open")
        default: return "\(entry.items.count)"
        }
    }
}

// MARK: - Listen
//
// Alle Zeilen einer Größe sind gleich hoch und haben dieselben Spalten: Kreis oder Symbol, Titel, Datum, Restzeit.
// Wie viele hineinpassen, ergibt sich aus der Höhe des Widgets und der eingestellten Schriftgröße.

private struct LargeList: View {
    @Environment(\.theme) private var theme
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 25
    @ScaledMetric(relativeTo: .caption) private var titleHeight: CGFloat = 23

    var body: some View {
        GeometryReader { proxy in
            let groups = WidgetListPlanner.fitting(
                WidgetListPlanner.groups(entry.items, now: entry.date, calendar: WidgetData.calendar),
                height: proxy.size.height, header: titleHeight, row: rowHeight
            )
            VStack(alignment: .leading, spacing: 0) {
                ForEach(groups) { group in
                    Text(group.kind.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(group.kind == .overdue ? theme.over : theme.ink2)
                        .lineLimit(1)
                        .frame(height: titleHeight, alignment: .bottomLeading)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(group.items) { item in
                        WidgetListRow(
                            info: CountdownInfo(item: item, now: entry.date, style: entry.style),
                            height: rowHeight, showsLine: item.id != group.items.last?.id
                        )
                    }
                }
            }
        }
    }
}

private struct MediumList: View {
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 25

    var body: some View {
        GeometryReader { proxy in
            // Zeilen dürfen etwas wachsen, damit unten kein Loch bleibt.
            let count = max(1, min(entry.items.count, 4, Int(proxy.size.height / rowHeight)))
            let visible = Array(entry.items.prefix(count))
            VStack(spacing: 0) {
                ForEach(visible) { item in
                    WidgetListRow(
                        info: CountdownInfo(item: item, now: entry.date, style: entry.style),
                        height: min(rowHeight * 1.12, proxy.size.height / CGFloat(max(3, count))), showsLine: item.id != visible.last?.id
                    )
                }
            }
        }
        .padding(.top, 6)
    }
}

/// Zeile für mittlere und große Widgets.
private struct WidgetListRow: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    let height: CGFloat
    let showsLine: Bool
    @ScaledMetric(relativeTo: .subheadline) private var markSize: CGFloat = 18
    /// Feste Breite, damit Zahlen und Daten in allen Zeilen untereinander stehen.
    @ScaledMetric(relativeTo: .subheadline) private var valueWidth: CGFloat = 62

    var body: some View {
        HStack(spacing: 9) {
            WidgetMark(item: info.item, size: markSize)
            Link(destination: AppFormat.url(for: info.item.id)) {
                HStack(spacing: 0) {
                    Text(info.item.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.ink)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(info.columnDate)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(theme.ink2)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.leading, 8)
                    WidgetValue(info: info)
                        .frame(width: valueWidth, alignment: .trailing)
                }
                .frame(maxHeight: .infinity)
                .overlay(alignment: .bottom) {
                    if showsLine {
                        Rectangle().fill(theme.line).frame(height: 0.7)
                    }
                }
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .contain)
    }
}

/// Kleines Widget: Farbstreifen, Titel, darunter die Restzeit.
private struct SmallList: View {
    @Environment(\.theme) private var theme
    let entry: UpcomingEntry
    @ScaledMetric(relativeTo: .footnote) private var rowHeight: CGFloat = 32

    var body: some View {
        GeometryReader { proxy in
            let count = max(1, min(entry.items.count, 3, Int(proxy.size.height / rowHeight)))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(entry.items.prefix(count)) { item in
                    let info = CountdownInfo(item: item, now: entry.date, style: entry.style)
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color.list(item.colorHex))
                            .frame(width: 3)
                            .padding(.vertical, 2.5)
                            .widgetAccentable()
                        VStack(alignment: .leading, spacing: 0) {
                            Text(item.title)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(theme.ink)
                                .lineLimit(1)
                            if info.state == .unscheduled {
                                Text(AppText.noDate).font(.caption).foregroundStyle(theme.ink2)
                            } else {
                                WidgetValue(info: info, font: .caption, unitFont: .caption)
                            }
                        }
                    }
                    .frame(height: min(rowHeight * 1.15, proxy.size.height / CGFloat(max(count, 3))))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.top, 7)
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
                            Text(info.shortText)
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
