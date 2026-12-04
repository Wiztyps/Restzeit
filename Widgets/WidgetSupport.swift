import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Daten

/// Zugriff auf den Schnappschuss, den die App in den App-Group-Container schreibt.
enum WidgetData {
    static var calendar: Calendar { AppFormat.calendar }

    /// Schnappschuss inklusive noch nicht übernommener Häkchen aus Widgets.
    static func snapshot() -> WidgetSnapshot {
        SharedStore.currentSnapshot()
    }

    /// Zeitpunkte für Timeline-Einträge (jetzt, Mitternacht, Termine mit Uhrzeit).
    static func entryDates(for items: [WidgetItem], now: Date) -> [Date] {
        let dates = WidgetTimelinePlanner.refreshDates(for: items, now: now, calendar: calendar)
        return dates.isEmpty ? [now] : dates
    }

    /// Relevanz für Smart Stacks: Fälliges und Überfälliges nach oben.
    static func relevance(for item: WidgetItem?, now: Date) -> TimelineEntryRelevance? {
        guard let item else { return nil }
        switch item.schedule.state(now: now, calendar: calendar) {
        case .overdue: return TimelineEntryRelevance(score: 80)
        case .today: return TimelineEntryRelevance(score: 100)
        case .upcoming:
            let days = item.schedule.dayDelta(now: now, calendar: calendar)
            return TimelineEntryRelevance(score: days <= 1 ? 60 : (days <= 7 ? 30 : 5))
        case .past, .completed: return TimelineEntryRelevance(score: 1)
        }
    }

    /// Beispiel für Vorschauen in der Widget-Galerie.
    static func placeholderItem(now: Date = .now) -> WidgetItem {
        let due = calendar.date(byAdding: .day, value: 12, to: calendar.startOfDay(for: now)) ?? now
        let created = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        return WidgetItem(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
            title: "Urlaub am Meer",
            symbolName: "airplane",
            colorHex: "#0A84FF",
            categoryID: nil,
            isPinned: true,
            schedule: ItemSchedule(kind: .event, dueDate: due, createdAt: created)
        )
    }

    static func placeholderList(now: Date = .now) -> [WidgetItem] {
        let start = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: start) ?? now }
        let entries: [(String, String, String, ItemKind, Int)] = [
            ("Wasserfilter wechseln", "drop.fill", "#30B0C7", .task, -2),
            ("Pflanzen gießen", "leaf.fill", "#34C759", .task, 0),
            ("Geburtstag Anna", "gift.fill", "#FF2D55", .event, 3),
            ("Rauchmelder testen", "wrench.and.screwdriver.fill", "#FF9500", .task, 9),
            ("Urlaub am Meer", "airplane", "#0A84FF", .event, 12),
            ("Zahnarzt-Kontrolle", "cross.case.fill", "#FF2D55", .task, 21),
            ("Steuererklärung", "eurosign.circle.fill", "#FF9500", .task, 40)
        ]
        return entries.enumerated().map { index, entry in
            WidgetItem(
                id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012ld", index + 10)) ?? UUID(),
                title: entry.0,
                symbolName: entry.1,
                colorHex: entry.2,
                categoryID: nil,
                isPinned: false,
                schedule: ItemSchedule(kind: entry.3, dueDate: day(entry.4), createdAt: day(entry.4 - 30))
            )
        }
    }
}

/// Fertig berechnete Texte und Farben eines Eintrags zu einem Zeitpunkt.
struct CountdownInfo {
    let item: WidgetItem
    let now: Date
    let state: DueState
    let dayDelta: Int
    let due: Date
    let badge: CountdownBadgeText
    let phrase: String
    let dateText: String
    let ruleText: String?
    let progress: Double?

    init(item: WidgetItem, now: Date, style: CountdownStyle) {
        let calendar = WidgetData.calendar
        let schedule = item.schedule
        self.item = item
        self.now = now
        state = schedule.state(now: now, calendar: calendar)
        dayDelta = schedule.dayDelta(now: now, calendar: calendar)
        due = schedule.effectiveDueDate(now: now, calendar: calendar)
        badge = Countdown.badge(for: schedule, now: now, calendar: calendar)
        phrase = Countdown.phrase(for: schedule, now: now, calendar: calendar, style: style)
        dateText = AppFormat.listDate(due, isAllDay: schedule.isAllDay, now: now)
        ruleText = schedule.rule.isRepeating ? GermanText.ruleDescription(schedule.rule) : nil
        progress = schedule.progress(now: now, calendar: calendar)
    }

    var itemColor: Color { Color(hex: item.colorHex) }

    /// Aufgaben, die noch offen sind, bekommen ein Häkchen.
    var canComplete: Bool { item.schedule.kind == .task && !item.schedule.isCompleted }

    /// Termin mit Uhrzeit, der heute noch kommt: laufender Countdown statt Tageszahl.
    var showsTimer: Bool { state == .today && !item.schedule.isAllDay && due > now }

    /// Farbe für den großen Wert: nur Überfälliges und Heutiges werden hervorgehoben.
    var emphasis: Color {
        switch state {
        case .overdue: return .red
        case .today: return .orange
        default: return .primary
        }
    }

    /// Sehr kurzer Wert für kleine Flächen: „12“, „Heute“, „−3“, „20:00“.
    var compactValue: String {
        if state == .today && !item.schedule.isAllDay {
            return AppFormat.dates.time(due)
        }
        return badge.value
    }

    /// Kurzer Text für Listenzeilen: „12 Tage“, „Morgen“, „Heute“, „−3 Tage“, „20:00“.
    var shortText: String {
        switch state {
        case .today:
            return item.schedule.isAllDay ? "Heute" : AppFormat.dates.time(due)
        case .upcoming where dayDelta == 1:
            return "Morgen"
        case .overdue where badge.value == "Heute":
            return "Heute"
        default:
            return badge.unit.isEmpty ? badge.value : "\(badge.value) \(badge.unit)"
        }
    }
}

// MARK: - Bausteine

/// Symbol in einem farbigen, abgerundeten Quadrat.
struct WidgetIcon: View {
    let symbol: String
    let colorHex: String
    var size: CGFloat = 28

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color(hex: colorHex).gradient, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .widgetAccentable()
            .accessibilityHidden(true)
    }
}

/// Häkchen, das eine Aufgabe direkt im Widget erledigt (iOS 17+).
struct WidgetCompleteButton: View {
    let itemID: UUID
    var font: Font = .title2

    var body: some View {
        Button(intent: CompleteItemIntent(itemID: itemID)) {
            Image(systemName: "checkmark.circle")
                .font(font)
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Als erledigt markieren")
    }
}

/// Großer Restzeit-Wert mit Einheit – oder laufender Countdown für heutige Termine mit Uhrzeit.
struct CountdownValueView: View {
    let info: CountdownInfo
    var valueSize: CGFloat = 34

    var body: some View {
        if info.showsTimer {
            Text(timerInterval: info.now...info.due, countsDown: true)
                .font(.system(size: valueSize * 0.8, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(info.emphasis)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(info.badge.value)
                    .font(.system(size: valueSize, weight: .bold, design: .rounded))
                    .foregroundStyle(info.emphasis)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !info.badge.unit.isEmpty {
                    Text(info.badge.unit)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }
}

/// Hinweis statt Inhalt (keine Einträge, kein Zugriff …).
struct WidgetMessageView: View {
    @Environment(\.widgetFamily) private var family
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        switch family {
        case .accessoryInline:
            Label(title, systemImage: symbol)
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: symbol)
                    .font(.title3)
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label(title, systemImage: symbol)
                    .font(.headline)
                    .widgetAccentable()
                Text(message)
                    .font(.caption)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(Color.brand)
                    .widgetAccentable()
                Spacer(minLength: 0)
                Text(title)
                    .font(.headline)
                    .lineLimit(2)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

enum WidgetMessages {
    static let unavailableTitle = "Widget einrichten"
    static let unavailableText = "Für Widgets braucht Restzeit eine App Group. Details in der App unter Einstellungen → Widgets einrichten."
    static let emptyTitle = "Nichts steht an"
    static let emptyText = "Tippe, um einen Eintrag anzulegen."
}

extension View {
    /// Hintergrund für Home-Bildschirm-Widgets; auf dem Sperrbildschirm blendet iOS ihn aus.
    func restzeitWidgetBackground(tint: Color? = nil) -> some View {
        containerBackground(for: .widget) {
            if let tint {
                LinearGradient(
                    colors: [tint.opacity(0.16), Color(.systemBackground)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                Color(.systemBackground)
            }
        }
    }
}

enum WidgetLinks {
    static let overview = URL(string: "restzeit://overview")!
    static let newItem = URL(string: "restzeit://new")!
}
