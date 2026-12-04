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
        UpcomingEntry(date: .now, title: "Anstehend", symbol: "hourglass", items: WidgetData.placeholderList(), style: .days, isAvailable: true)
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
        case (nil, .tasks): title = "Aufgaben"
        case (nil, .events): title = "Ereignisse"
        case (nil, .all): title = "Anstehend"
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
        .description("Die nächsten Termine – optional nur eine Kategorie, nur Aufgaben oder nur Ereignisse.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

struct UpcomingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: UpcomingEntry

    var body: some View {
        content
            .environment(\.locale, AppFormat.locale)
            .restzeitWidgetBackground()
    }

    @ViewBuilder
    private var content: some View {
        if !entry.isAvailable {
            WidgetMessageView(symbol: "square.grid.2x2", title: WidgetMessages.unavailableTitle, message: WidgetMessages.unavailableText)
                .widgetURL(WidgetLinks.overview)
        } else if family == .accessoryRectangular {
            RectangularListView(entry: entry)
                .widgetURL(WidgetLinks.overview)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.bottom, family == .systemSmall ? 6 : 8)
                if entry.items.isEmpty {
                    emptyState
                } else {
                    rows
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(WidgetLinks.overview)
        }
    }

    private var rowLimit: Int {
        switch family {
        case .systemSmall: return 3
        case .systemMedium: return 3
        case .systemLarge: return 7
        default: return 3
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: entry.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.brand)
                .widgetAccentable()
            Text(entry.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Spacer(minLength: 4)
            if !entry.items.isEmpty {
                Text("\(entry.items.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(WidgetMessages.emptyTitle)
                .font(.headline)
            Text("Hier erscheinen deine nächsten Termine.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var rows: some View {
        let visible = Array(entry.items.prefix(rowLimit))
        let hidden = entry.items.count - visible.count
        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(visible) { item in
                    SmallRow(info: CountdownInfo(item: item, now: entry.date, style: entry.style))
                }
                Spacer(minLength: 0)
                if hidden > 0 {
                    Text("+ \(hidden) weitere")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: family == .systemLarge ? 8 : 6) {
                ForEach(visible) { item in
                    ListRow(info: CountdownInfo(item: item, now: entry.date, style: entry.style))
                }
                Spacer(minLength: 0)
                if hidden > 0 {
                    Text(hidden == 1 ? "+ 1 weiterer Eintrag" : "+ \(hidden) weitere Einträge")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Zeilen

/// Zeile für das kleine Widget: Farbmarke, Titel, kurze Restzeit.
private struct SmallRow: View {
    let info: CountdownInfo

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(info.itemColor)
                .frame(width: 4, height: 26)
                .widgetAccentable()
            VStack(alignment: .leading, spacing: 0) {
                Text(info.item.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text(info.shortText)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(info.state == .upcoming ? Color.secondary : info.emphasis)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Zeile für mittlere und große Widgets: Symbol, Titel, Datum, Restzeit und Häkchen.
private struct ListRow: View {
    let info: CountdownInfo

    var body: some View {
        HStack(spacing: 10) {
            Link(destination: AppFormat.url(for: info.item.id)) {
                HStack(spacing: 10) {
                    WidgetIcon(symbol: info.item.symbolName, colorHex: info.item.colorHex, size: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(info.item.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text(info.dateText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Text(info.shortText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(info.state == .upcoming ? Color.primary : info.emphasis)
                        .lineLimit(1)
                }
            }
            if info.canComplete {
                WidgetCompleteButton(itemID: info.item.id, font: .title3)
            } else {
                // Platzhalter, damit die Restzeiten bündig bleiben.
                Image(systemName: "circle")
                    .font(.title3)
                    .hidden()
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Sperrbildschirm: bis zu drei Termine in Kurzform.
private struct RectangularListView: View {
    let entry: UpcomingEntry

    var body: some View {
        if entry.items.isEmpty {
            VStack(alignment: .leading, spacing: 1) {
                Label(entry.title, systemImage: entry.symbol)
                    .font(.headline)
                    .widgetAccentable()
                Text(WidgetMessages.emptyTitle)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
                        Text(info.shortText)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }
                    .font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
