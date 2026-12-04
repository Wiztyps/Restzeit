import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct CountdownEntry: TimelineEntry {
    enum Content {
        case item(WidgetItem, category: WidgetCategory?)
        /// Keine aktiven Einträge.
        case empty
        /// Der gewählte Eintrag ist erledigt oder gelöscht.
        case missing
        /// Keine App Group – Widgets sehen keine Daten.
        case unavailable
    }

    let date: Date
    let content: Content
    let style: CountdownStyle
    var relevance: TimelineEntryRelevance?
}

struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: .now, content: .item(WidgetData.placeholderItem(), category: nil), style: .days)
    }

    func snapshot(for configuration: CountdownWidgetIntent, in context: Context) async -> CountdownEntry {
        let snapshot = WidgetData.snapshot()
        // In der Widget-Galerie ein Beispiel zeigen, solange es noch keine Daten gibt.
        if context.isPreview && snapshot.items.isEmpty {
            return placeholder(in: context)
        }
        return entry(for: configuration, at: .now, snapshot: snapshot)
    }

    func timeline(for configuration: CountdownWidgetIntent, in context: Context) async -> Timeline<CountdownEntry> {
        let now = Date.now
        let snapshot = WidgetData.snapshot()
        let relevant: [WidgetItem]
        if let selected = configuration.item {
            relevant = snapshot.items.filter { $0.id == selected.id }
        } else {
            // Ohne Auswahl kann der angezeigte Eintrag wechseln – alle aktiven berücksichtigen.
            relevant = snapshot.upcoming(now: now, calendar: WidgetData.calendar)
        }
        let entries = WidgetData.entryDates(for: relevant, now: now).map {
            entry(for: configuration, at: $0, snapshot: snapshot)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func entry(for configuration: CountdownWidgetIntent, at date: Date, snapshot: WidgetSnapshot) -> CountdownEntry {
        let style = snapshot.countdownStyle
        guard AppGroup.isAvailable else {
            return CountdownEntry(date: date, content: .unavailable, style: style)
        }
        let item: WidgetItem?
        if let selected = configuration.item {
            item = snapshot.items.first { $0.id == selected.id }
            if item == nil {
                return CountdownEntry(date: date, content: .missing, style: style)
            }
        } else {
            item = snapshot.defaultItem(now: date, calendar: WidgetData.calendar)
        }
        guard let item else {
            return CountdownEntry(date: date, content: .empty, style: style)
        }
        return CountdownEntry(
            date: date,
            content: .item(item, category: snapshot.category(for: item.categoryID)),
            style: style,
            relevance: WidgetData.relevance(for: item, now: date)
        )
    }
}

// MARK: - Widget

struct CountdownWidget: Widget {
    static let kind = "CountdownWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: CountdownWidgetIntent.self, provider: CountdownProvider()) { entry in
            CountdownWidgetView(entry: entry)
        }
        .configurationDisplayName("Countdown")
        .description("Restzeit bis zu einem Termin – mit Häkchen für Aufgaben.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        content
            .environment(\.locale, AppFormat.locale)
    }

    @ViewBuilder
    private var content: some View {
        switch entry.content {
        case .item(let item, let category):
            let info = CountdownInfo(item: item, now: entry.date, style: entry.style)
            itemView(info: info, category: category)
                .widgetURL(AppFormat.url(for: item.id))
                .restzeitWidgetBackground(tint: isSystemFamily ? info.itemColor : nil)
        case .empty:
            WidgetMessageView(symbol: "checkmark.circle", title: WidgetMessages.emptyTitle, message: WidgetMessages.emptyText)
                .widgetURL(WidgetLinks.newItem)
                .restzeitWidgetBackground()
        case .missing:
            WidgetMessageView(
                symbol: "questionmark.circle",
                title: "Eintrag nicht gefunden",
                message: "Er wurde erledigt oder gelöscht. Halte das Widget gedrückt, um einen anderen zu wählen."
            )
            .widgetURL(WidgetLinks.overview)
            .restzeitWidgetBackground()
        case .unavailable:
            WidgetMessageView(symbol: "square.grid.2x2", title: WidgetMessages.unavailableTitle, message: WidgetMessages.unavailableText)
                .widgetURL(WidgetLinks.overview)
                .restzeitWidgetBackground()
        }
    }

    private var isSystemFamily: Bool {
        switch family {
        case .systemSmall, .systemMedium, .systemLarge, .systemExtraLarge: return true
        default: return false
        }
    }

    @ViewBuilder
    private func itemView(info: CountdownInfo, category: WidgetCategory?) -> some View {
        switch family {
        case .accessoryCircular:
            CircularCountdownView(info: info)
        case .accessoryRectangular:
            RectangularCountdownView(info: info)
        case .accessoryInline:
            InlineCountdownView(info: info)
        case .systemMedium:
            MediumCountdownView(info: info, category: category)
        default:
            SmallCountdownView(info: info)
        }
    }
}

// MARK: - Home-Bildschirm

private struct SmallCountdownView: View {
    let info: CountdownInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                WidgetIcon(symbol: info.item.symbolName, colorHex: info.item.colorHex, size: 30)
                Spacer(minLength: 4)
                if info.canComplete {
                    WidgetCompleteButton(itemID: info.item.id)
                }
            }
            Spacer(minLength: 4)
            Text(info.item.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            CountdownValueView(info: info, valueSize: 34)
            Text(info.dateText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct MediumCountdownView: View {
    let info: CountdownInfo
    let category: WidgetCategory?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    WidgetIcon(symbol: info.item.symbolName, colorHex: info.item.colorHex, size: 30)
                    if let category {
                        Text(category.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Text(info.item.title)
                    .font(.headline)
                    .lineLimit(2)
                Text(info.phrase)
                    .font(.subheadline)
                    .foregroundStyle(info.state == .upcoming ? Color.secondary : info.emphasis)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Label(info.dateText, systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if let rule = info.ruleText {
                    Label(rule, systemImage: "repeat")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) {
                if info.canComplete {
                    WidgetCompleteButton(itemID: info.item.id, font: .title)
                }
                Spacer(minLength: 0)
                CountdownValueView(info: info, valueSize: 44)
                if let progress = info.progress, info.state != .past {
                    ProgressView(value: progress)
                        .tint(info.itemColor)
                        .frame(width: 96)
                        .accessibilityLabel("Fortschritt")
                        .accessibilityValue("\(Int((progress * 100).rounded())) Prozent")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Sperrbildschirm

private struct CircularCountdownView: View {
    let info: CountdownInfo

    var body: some View {
        if let progress = info.progress, info.state == .upcoming || info.state == .today {
            Gauge(value: progress) {
                Image(systemName: info.item.symbolName)
            } currentValueLabel: {
                Text(info.compactValue)
                    .minimumScaleFactor(0.5)
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
            .accessibilityLabel("\(info.item.title), \(info.phrase)")
        } else {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: info.item.symbolName)
                        .font(.caption)
                        .widgetAccentable()
                    Text(info.compactValue)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    if !info.badge.unit.isEmpty, info.state != .today {
                        Text(info.badge.unit)
                            .font(.system(size: 9, weight: .medium))
                            .lineLimit(1)
                    }
                }
                .padding(4)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(info.item.title), \(info.phrase)")
        }
    }
}

private struct RectangularCountdownView: View {
    let info: CountdownInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(info.item.title, systemImage: info.item.symbolName)
                .font(.headline)
                .lineLimit(1)
                .widgetAccentable()
            if info.showsTimer {
                Text(timerInterval: info.now...info.due, countsDown: true)
                    .monospacedDigit()
                    .lineLimit(1)
            } else {
                Text(info.phrase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(info.dateText)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct InlineCountdownView: View {
    let info: CountdownInfo

    var body: some View {
        ViewThatFits {
            Label("\(info.item.title) · \(info.phrase)", systemImage: info.item.symbolName)
            Label("\(info.item.title) · \(info.shortText)", systemImage: info.item.symbolName)
            Label(info.shortText, systemImage: info.item.symbolName)
        }
    }
}
