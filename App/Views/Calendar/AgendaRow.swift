import RestzeitCore
import SwiftUI

/// Zeile der Tagesliste: links die Uhrzeit, daneben der Balken in der Farbe der Liste. Aufgaben lassen sich rechts abhaken.
struct AgendaRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(MirrorService.self) private var mirror

    let slot: AgendaSlot
    /// Eigener Eintrag, auch der zu etwas Erledigtem.
    let item: CountdownItem?
    /// Termin aus einem iOS-Kalender, der hier nur angezeigt wird.
    let event: OverlayEvent?
    let record: CompletionRecord?
    let onEdit: (CountdownItem) -> Void

    /// Wächst mit der Schriftgröße, damit die Balken untereinander stehen.
    @ScaledMetric(relativeTo: .subheadline) private var timeWidth: CGFloat = 46
    private let spacing: CGFloat = 12
    private let barWidth: CGFloat = 4

    var body: some View {
        // Der Pfeil am Zeilenende entfällt wie in der Übersicht.
        ZStack {
            if let item {
                NavigationLink(value: Route.item(item.id)) { EmptyView() }
                    .opacity(0)
            }
            row
        }
        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
        .alignmentGuide(.listRowSeparatorLeading) { _ in
            typeSize.isAccessibilitySize ? barWidth + spacing : timeWidth + barWidth + 2 * spacing
        }
        .contextMenu {
            if let item, record == nil {
                ItemContextMenu(item: item) { onEdit(item) }
            }
        }
    }

    private var row: some View {
        HStack(spacing: spacing) {
            // Bei sehr großer Schrift bliebe neben der Uhrzeit kein Platz für den Titel.
            if !typeSize.isAccessibilitySize {
                timeColumn
                    .frame(width: timeWidth, alignment: .trailing)
            }
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color.list(event?.colorHex ?? item?.displayColorHex ?? ColorPalette.brandHex))
                .opacity(record == nil ? 1 : 0.4)
                .frame(width: barWidth, height: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                if typeSize.isAccessibilitySize {
                    Text(timeText)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.ink2)
                }
                title
                if !details.isEmpty { detailLine }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            mark
        }
        .padding(.vertical, 5)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    // MARK: Uhrzeit

    private var timeColumn: some View {
        VStack(alignment: .trailing, spacing: 0) {
            switch slot.time {
            case .allDay:
                strong(L("ganzt.", "all day"))
            case .from(let start, let end):
                strong(AppFormat.dates.time(start))
                if let end { weak(AppFormat.dates.time(end)) }
            case .until(let end):
                weak(L("bis", "until"))
                strong(AppFormat.dates.time(end))
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(timeText)
    }

    private func strong(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(record == nil ? theme.ink : theme.ink2)
    }

    private func weak(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(theme.ink2)
    }

    private var timeText: String {
        let dates = AppFormat.dates
        switch slot.time {
        case .allDay: return L("ganztägig", "all day")
        case .from(let start, let end?): return L("\(dates.time(start)) bis \(dates.time(end))", "\(dates.time(start)) to \(dates.time(end))")
        case .from(let start, nil): return dates.time(start)
        case .until(let end): return L("bis \(dates.time(end))", "until \(dates.time(end))")
        }
    }

    // MARK: Titel

    @ViewBuilder
    private var title: some View {
        if let item, record == nil {
            EntryTitle(item: item)
        } else {
            Text(slot.item.title)
                .font(.body.weight(.semibold))
                .foregroundStyle(record == nil ? theme.ink : theme.ink2)
                .lineLimit(2)
        }
    }

    private var detailLine: some View {
        HStack(spacing: 5) {
            if isFromCalendar {
                Image(systemName: "calendar")
                    .font(.caption2.weight(.semibold))
                    .accessibilityHidden(true)
            }
            Text(details.joined(separator: " · "))
                .lineLimit(1)
        }
        .font(.footnote)
        .foregroundStyle(theme.ink2)
    }

    /// „bis Sa., 2. Jan. · Familie · Stadthalle“
    private var details: [String] {
        var result: [String] = []
        if let lastDay = slot.lastDay {
            let date = AppFormat.dates.short(lastDay)
            result.append(L("bis \(date)", "until \(date)"))
        }
        if let record {
            result.append(record.wasSkipped ? L("Übersprungen", "Skipped") : L("Erledigt", "Done"))
            result.append(item?.category?.name ?? "")
        } else if let item {
            result.append(item.category?.name ?? "")
            if item.rule.isRepeating { result.append(AppText.ruleDescription(item.rule)) }
            result.append(item.location)
        } else if let event {
            result += [event.calendarTitle, event.location]
        }
        return result.filter { !$0.isEmpty }
    }

    private var isFromCalendar: Bool {
        guard record == nil else { return false }
        return event != nil || mirror.link(forCategory: item?.category?.id)?.kind == .event
    }

    // MARK: Abhaken

    @ViewBuilder
    private var mark: some View {
        if let record {
            Image(systemName: record.wasSkipped ? "forward.fill" : "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(record.wasSkipped ? theme.ink2 : theme.good)
                .accessibilityHidden(true)
        } else if let item, item.kind == .task {
            // Bei künftigen Terminen einer Serie gibt es noch nichts abzuhaken.
            EntryMark(item: item, canComplete: AppFormat.calendar.isDate(slot.item.start, inSameDayAs: item.dueDate))
        }
    }
}

/// Ende der Tagesliste: bis wann sie reicht und wo sich das ändern lässt.
struct AgendaEnd: View {
    @Environment(\.theme) private var theme
    let date: Date
    /// `nil`, solange es dafür noch keine Einstellung gibt.
    let onChange: (() -> Void)?

    var body: some View {
        Section {
            VStack(spacing: 0) {
                Text(L("Bis \(AppFormat.longDate(date))", "Until \(AppFormat.longDate(date))"))
                    .foregroundStyle(theme.ink2)
                if let onChange {
                    Button(action: onChange) {
                        Text(L("Zeitraum ändern", "Change time span"))
                            .fontWeight(.medium)
                            .frame(minHeight: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(theme.accent)
                }
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
            .bareRow(top: 2, bottom: 8)
        }
    }
}
