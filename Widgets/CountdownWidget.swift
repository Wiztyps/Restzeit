import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct CountdownEntry: TimelineEntry {
    enum Content {
        case item(WidgetItem, category: WidgetCategory?)
        case message(WidgetMessageView.Reason)
    }

    let date: Date
    let content: Content
    let style: CountdownStyle
    var relevance: TimelineEntryRelevance?
}

struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        LanguageChoice.apply()
        return CountdownEntry(date: .now, content: .item(WidgetData.placeholderItem(), category: nil), style: .days)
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
            return CountdownEntry(date: date, content: .message(.unavailable), style: style)
        }
        let item: WidgetItem?
        if let selected = configuration.item {
            item = snapshot.items.first { $0.id == selected.id }
            if item == nil {
                return CountdownEntry(date: date, content: .message(.missing), style: style)
            }
        } else {
            item = snapshot.defaultItem(now: date, calendar: WidgetData.calendar)
        }
        guard let item else {
            return CountdownEntry(date: date, content: .message(.empty), style: style)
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
        .description("Ein Eintrag mit seiner Restzeit. Aufgaben kannst du direkt abhaken.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        let _ = LanguageChoice.apply()
        content
            .widgetStyle()
    }

    @ViewBuilder
    private var content: some View {
        switch entry.content {
        case .item(let item, let category):
            itemView(info: CountdownInfo(item: item, now: entry.date, style: entry.style), category: category)
                .widgetURL(AppFormat.url(for: item.id))
        case .message(let reason):
            WidgetMessageView(reason: reason)
                .widgetURL(reason == .empty ? WidgetLinks.newItem : WidgetLinks.overview)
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
    @Environment(\.theme) private var theme
    let info: CountdownInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            WidgetMark(item: info.item, size: 28)
            Spacer(minLength: 4)
            Text(info.item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            CountdownValueView(info: info, valueSize: 36)
            if !info.dateText.isEmpty {
                Text(info.dateText)
                    .font(.caption)
                    .foregroundStyle(theme.ink2)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct MediumCountdownView: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    let category: WidgetCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                WidgetMark(item: info.item, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(info.item.title)
                        .font(.headline)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                    Text(details)
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            Spacer(minLength: 4)
            HStack(alignment: .lastTextBaseline) {
                CountdownValueView(info: info, valueSize: 44)
                Spacer(minLength: 8)
                Text(info.dateText)
                    .font(.subheadline)
                    .foregroundStyle(theme.ink2)
                    .lineLimit(1)
            }
            if let progress = info.progress, info.state != .past {
                WidgetBar(fraction: 1 - progress, color: Color.list(info.item.colorHex), track: theme.fill)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var details: String {
        [category?.name, info.ruleText].compactMap { $0 }.joined(separator: " · ")
    }
}

/// Leiste, die mit der Restzeit kürzer wird.
struct WidgetBar: View {
    let fraction: Double
    let color: Color
    let track: Color
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(color)
                    .frame(width: max(height, proxy.size.width * min(1, max(0, fraction))))
                    .widgetAccentable()
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(L("Restliche Zeit", "Time left"))
        .accessibilityValue("\(Int((min(1, max(0, fraction)) * 100).rounded())) %")
    }
}

// MARK: - Sperrbildschirm

struct CircularCountdownView: View {
    let info: CountdownInfo

    var body: some View {
        Group {
            if let progress = info.progress, info.state == .upcoming || info.state == .today {
                Gauge(value: 1 - progress) {
                    Text(info.badge.unit)
                } currentValueLabel: {
                    Text(info.compactValue)
                        .minimumScaleFactor(0.5)
                }
                .gaugeStyle(.accessoryCircular)
                .widgetAccentable()
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: info.item.symbolName)
                            .font(.caption)
                            .widgetAccentable()
                        Text(info.compactValue)
                            .font(.system(size: 18, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        if !info.badge.unit.isEmpty {
                            Text(info.badge.unit)
                                .font(.system(size: 9, weight: .medium))
                                .lineLimit(1)
                        }
                    }
                    .padding(4)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(info.item.title), \(info.phrase)")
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
            if !info.dateText.isEmpty {
                Text(info.dateText)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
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
