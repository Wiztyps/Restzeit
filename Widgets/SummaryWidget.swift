import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct SummaryEntry: TimelineEntry {
    let date: Date
    let overdue: Int
    let today: Int
    let week: Int
    let next: WidgetItem?
    let style: CountdownStyle
    let isAvailable: Bool
    var relevance: TimelineEntryRelevance?

    static func make(at date: Date, snapshot: WidgetSnapshot, isAvailable: Bool) -> SummaryEntry {
        let calendar = WidgetData.calendar
        var overdue = 0, today = 0, week = 0
        for item in snapshot.items {
            let schedule = item.schedule
            switch schedule.state(now: date, calendar: calendar) {
            case .overdue: overdue += 1
            case .today: today += 1
            case .upcoming:
                if schedule.dayDelta(now: date, calendar: calendar) <= 7 { week += 1 }
            case .completed, .past: break
            }
        }
        // Als „Nächstes“ zählt der nächste Termin, der noch nicht überfällig ist.
        let next = snapshot.upcoming(now: date, calendar: calendar)
            .first { $0.schedule.state(now: date, calendar: calendar) != .overdue }
        let score: Float = overdue + today > 0 ? 70 : 10
        return SummaryEntry(
            date: date, overdue: overdue, today: today, week: week, next: next,
            style: snapshot.countdownStyle, isAvailable: isAvailable,
            relevance: TimelineEntryRelevance(score: score)
        )
    }
}

struct SummaryProvider: TimelineProvider {
    func placeholder(in context: Context) -> SummaryEntry {
        let snapshot = WidgetSnapshot(generatedAt: .now, countdownStyle: .days, items: WidgetData.placeholderList(), categories: [])
        return SummaryEntry.make(at: .now, snapshot: snapshot, isAvailable: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        let snapshot = WidgetData.snapshot()
        if context.isPreview && snapshot.items.isEmpty {
            completion(placeholder(in: context))
            return
        }
        completion(SummaryEntry.make(at: .now, snapshot: snapshot, isAvailable: AppGroup.isAvailable))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let now = Date.now
        let snapshot = WidgetData.snapshot()
        let available = AppGroup.isAvailable
        let entries = WidgetData.entryDates(for: snapshot.items, now: now).map {
            SummaryEntry.make(at: $0, snapshot: snapshot, isAvailable: available)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Widget

struct SummaryWidget: Widget {
    static let kind = "SummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: SummaryProvider()) { entry in
            SummaryWidgetView(entry: entry)
        }
        .configurationDisplayName("Überblick")
        .description("Wie viel überfällig und heute fällig ist – auf einen Blick.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SummaryWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SummaryEntry

    var body: some View {
        content
            .environment(\.locale, AppFormat.locale)
            .widgetURL(WidgetLinks.overview)
            .restzeitWidgetBackground()
    }

    private var dueCount: Int { entry.overdue + entry.today }

    /// „2 überfällig · 3 heute“ bzw. „Heute nichts fällig“.
    private var statusText: String {
        var parts: [String] = []
        if entry.overdue > 0 { parts.append("\(entry.overdue) überfällig") }
        if entry.today > 0 { parts.append("\(entry.today) heute") }
        return parts.isEmpty ? "Heute nichts fällig" : parts.joined(separator: " · ")
    }

    private var nextText: String? {
        guard let next = entry.next else { return nil }
        let info = CountdownInfo(item: next, now: entry.date, style: entry.style)
        return "\(next.title): \(info.shortText)"
    }

    @ViewBuilder
    private var content: some View {
        if !entry.isAvailable {
            WidgetMessageView(symbol: "square.grid.2x2", title: WidgetMessages.unavailableTitle, message: WidgetMessages.unavailableText)
        } else {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: entry.overdue > 0 ? "exclamationmark.triangle.fill" : "checklist")
                            .font(.caption)
                            .widgetAccentable()
                        Text("\(dueCount)")
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .minimumScaleFactor(0.5)
                        Text("fällig")
                            .font(.system(size: 9, weight: .medium))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(statusText)
            case .accessoryInline:
                Label(statusText, systemImage: entry.overdue > 0 ? "exclamationmark.triangle" : "hourglass")
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Label("Restzeit", systemImage: "hourglass")
                        .font(.headline)
                        .widgetAccentable()
                    Text(statusText)
                        .lineLimit(1)
                    if let nextText {
                        Text(nextText)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                smallView
            }
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "hourglass")
                    .foregroundStyle(Color.brand)
                    .widgetAccentable()
                Text("Restzeit")
            }
            .font(.subheadline.weight(.semibold))
            CountRow(symbol: "exclamationmark.triangle.fill", tint: .red, label: "Überfällig", value: entry.overdue)
            CountRow(symbol: "sun.max.fill", tint: .orange, label: "Heute", value: entry.today)
            CountRow(symbol: "calendar", tint: Color.brand, label: "7 Tage", value: entry.week)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct CountRow: View {
    let symbol: String
    let tint: Color
    let label: String
    let value: Int

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(value > 0 ? tint : Color.secondary)
                .frame(width: 20)
                .widgetAccentable()
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 4)
            Text("\(value)")
                .font(.title3.weight(.bold))
                .foregroundStyle(value > 0 ? Color.primary : Color.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
