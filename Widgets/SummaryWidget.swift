import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct SummaryEntry: TimelineEntry {
    let date: Date
    let counts: OverviewCounts
    let next: WidgetItem?
    let style: CountdownStyle
    let isAvailable: Bool
    var relevance: TimelineEntryRelevance?

    static func make(at date: Date, snapshot: WidgetSnapshot, isAvailable: Bool) -> SummaryEntry {
        let calendar = WidgetData.calendar
        let counts = OverviewPlanner.counts(
            snapshot.visibleItems.map(\.overviewEntry),
            now: date, calendar: calendar
        )
        // Als „Nächstes“ zählt der nächste Termin, der noch nicht überfällig ist.
        let next = snapshot.upcoming(now: date, calendar: calendar).first {
            let state = $0.schedule.state(now: date, calendar: calendar)
            return state == .today || state == .upcoming
        }
        return SummaryEntry(
            date: date, counts: counts, next: next, style: snapshot.countdownStyle, isAvailable: isAvailable,
            relevance: TimelineEntryRelevance(score: counts.overdue + counts.today > 0 ? 70 : 10)
        )
    }
}

struct SummaryProvider: TimelineProvider {
    func placeholder(in context: Context) -> SummaryEntry {
        LanguageChoice.apply()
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
        .description("Überfällig, heute und die nächsten sieben Tage in Zahlen.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SummaryWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SummaryEntry

    var body: some View {
        let _ = LanguageChoice.apply()
        content
            .widgetURL(WidgetLinks.overview)
            .widgetStyle()
    }

    private var overdue: Int { entry.counts.overdue }
    private var dueCount: Int { entry.counts.overdue + entry.counts.today }

    /// „2 überfällig · 3 heute“ bzw. „Heute nichts fällig“.
    private var statusText: String {
        var parts: [String] = []
        if overdue > 0 { parts.append(L("\(overdue) überfällig", "\(overdue) overdue")) }
        if entry.counts.today > 0 { parts.append(L("\(entry.counts.today) heute", "\(entry.counts.today) today")) }
        return parts.isEmpty ? L("Heute nichts fällig", "Nothing due today") : parts.joined(separator: " · ")
    }

    private var next: CountdownInfo? {
        entry.next.map { CountdownInfo(item: $0, now: entry.date, style: entry.style) }
    }

    @ViewBuilder
    private var content: some View {
        if !entry.isAvailable {
            WidgetMessageView(reason: .unavailable)
        } else {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: overdue > 0 ? "exclamationmark.triangle.fill" : "checklist")
                            .font(.caption)
                            .widgetAccentable()
                        Text("\(dueCount)")
                            .font(.system(size: 22, weight: .semibold))
                            .minimumScaleFactor(0.5)
                        Text(L("fällig", "due"))
                            .font(.system(size: 9, weight: .medium))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(statusText)
            case .accessoryInline:
                Label(statusText, systemImage: overdue > 0 ? "exclamationmark.triangle" : "checklist")
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(L("Überblick", "Overview"))
                        .font(.headline)
                        .widgetAccentable()
                    Text(statusText)
                        .lineLimit(1)
                    if let next {
                        // Ein langer Titel wird gekürzt, die Uhrzeit nie.
                        HStack(spacing: 5) {
                            Text(next.item.title)
                            Text(next.glance)
                                .layoutPriority(1)
                        }
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                SummaryNumbers(date: entry.date, counts: entry.counts)
            }
        }
    }
}

/// Drei Zahlen untereinander wie in einer Tabelle.
private struct SummaryNumbers: View {
    @Environment(\.theme) private var theme
    let date: Date
    let counts: OverviewCounts

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(title: L("Überblick", "Overview"), detail: AppFormat.compactDate(date))
                .padding(.bottom, 6)
            row(L("Überfällig", "Overdue"), counts.overdue, tint: counts.overdue > 0 ? theme.over : nil)
            row(L("Heute", "Today"), counts.today)
            row(L("7 Tage", "7 days"), counts.week)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ label: String, _ value: Int, tint: Color? = nil) -> some View {
        VStack(spacing: 0) {
            WidgetRule()
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(tint ?? theme.ink2)
                Spacer(minLength: 4)
                Text(verbatim: "\(value)")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(tint ?? theme.ink)
                    .widgetAccentable(tint != nil)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
    }
}
