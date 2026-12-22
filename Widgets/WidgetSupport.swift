import AppIntents
import RestzeitCore
import SwiftUI
import WidgetKit

// MARK: - Daten

/// Zugriff auf den Schnappschuss, den die App in den App-Group-Container schreibt.
enum WidgetData {
    static var calendar: Calendar { AppFormat.calendar }

    /// Schnappschuss inklusive noch nicht übernommener Häkchen und geteilter Einträge.
    /// Stellt nebenbei die Sprache ein, in der alle Texte des Widgets entstehen.
    static func snapshot() -> WidgetSnapshot {
        LanguageChoice.apply()
        return SharedStore.currentSnapshot()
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
        case .unscheduled: return TimelineEntryRelevance(score: 2)
        case .past, .completed: return TimelineEntryRelevance(score: 1)
        }
    }

    /// Beispiel für Vorschauen in der Widget-Galerie.
    static func placeholderItem(now: Date = .now) -> WidgetItem {
        let due = calendar.date(byAdding: .day, value: 13, to: calendar.noon(of: now)) ?? now
        let created = calendar.date(byAdding: .day, value: -27, to: now) ?? now
        return WidgetItem(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
            title: L("Urlaub am Meer", "Holiday by the sea"),
            symbolName: "beach.umbrella.fill",
            colorHex: "#2A7AB8",
            categoryID: nil,
            isPinned: true,
            schedule: ItemSchedule(kind: .event, dueDate: due, createdAt: created)
        )
    }

    static func placeholderList(now: Date = .now) -> [WidgetItem] {
        let noon = calendar.noon(of: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: noon) ?? now }
        let entries: [(String, String, String, ItemKind, Int)] = [
            (L("Wasserfilter wechseln", "Change water filter"), "drop.fill", "#1F8A5B", .task, -2),
            (L("Pflanzen gießen", "Water the plants"), "leaf.fill", "#1F8A5B", .task, 0),
            (L("Geburtstag Anna", "Anna's birthday"), "gift.fill", "#C2305E", .event, 3),
            (L("Paket abholen", "Pick up parcel"), "shippingbox.fill", "#5042CE", .task, 4),
            (L("Rauchmelder testen", "Test smoke detectors"), "smoke.fill", "#1F8A5B", .task, 9),
            (L("Urlaub am Meer", "Holiday by the sea"), "beach.umbrella.fill", "#2A7AB8", .event, 13),
            (L("Zahnarzt-Kontrolle", "Dental check-up"), "cross.case.fill", "#C2305E", .task, 21),
            (L("Steuererklärung", "Tax return"), "doc.text.fill", "#B4690E", .task, 40)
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

/// Fertig berechnete Texte eines Eintrags zu einem Zeitpunkt.
struct CountdownInfo {
    let item: WidgetItem
    let now: Date
    let state: DueState
    let dayDelta: Int
    let due: Date
    let badge: CountdownBadgeText
    let phrase: String
    /// Datum für einzelne Einträge, leer ohne Termin.
    let dateText: String
    let ruleText: String?
    let progress: Double?

    init(item: WidgetItem, now: Date, style: CountdownStyle) {
        let calendar = WidgetData.calendar
        let schedule = item.schedule
        self.item = item
        self.now = now
        state = schedule.state(now: now, calendar: calendar)
        due = schedule.effectiveDueDate(now: now, calendar: calendar)
        dayDelta = schedule.hasDueDate ? schedule.dayDelta(now: now, calendar: calendar) : 0
        badge = Countdown.badge(for: schedule, now: now, calendar: calendar)
        phrase = Countdown.phrase(for: schedule, now: now, calendar: calendar, style: style)
        dateText = schedule.hasDueDate ? AppFormat.listDate(due, isAllDay: schedule.isAllDay, now: now) : ""
        ruleText = schedule.rule.isRepeating ? AppText.ruleDescription(schedule.rule) : nil
        progress = schedule.progress(now: now, calendar: calendar)
    }

    /// Aufgaben, die noch offen sind, lassen sich abhaken.
    var canComplete: Bool { item.schedule.kind == .task && !item.schedule.isCompleted }

    /// Termin mit Uhrzeit, der heute noch kommt: laufender Countdown statt Tageszahl.
    var showsTimer: Bool { state == .today && !item.schedule.isAllDay && due > now }

    /// Wert und Einheit für Listenzeilen: „12 Tage“, „Morgen“, „17:00“, „−3 Tage“.
    var short: CountdownBadgeText {
        switch state {
        case .today:
            return CountdownBadgeText(value: item.schedule.isAllDay ? L("Heute", "Today") : AppFormat.dates.time(due), unit: "")
        case .upcoming where dayDelta == 1:
            return CountdownBadgeText(value: L("Morgen", "Tomorrow"), unit: "")
        case .overdue where dayDelta == 0:
            // Heute mit Uhrzeit, aber schon vorbei
            return CountdownBadgeText(value: AppFormat.dates.time(due), unit: "")
        default:
            return badge
        }
    }

    /// Dasselbe als ein Text.
    var shortText: String { short.unit.isEmpty ? short.value : "\(short.value) \(short.unit)" }

    /// Sehr kurzer Wert für kleine Flächen: „12“, „Heute“, „−3“, „20:00“.
    var compactValue: String {
        state == .today && !item.schedule.isAllDay ? AppFormat.dates.time(due) : badge.value
    }

    /// „24. Dez.“ für die Datumsspalte. Heute steht dort nichts, das sagt schon der Wert daneben.
    var columnDate: String {
        item.schedule.hasDueDate && dayDelta != 0 ? AppFormat.compactDate(due) : ""
    }
}

// MARK: - Bausteine

/// Kreis zum Abhaken (Aufgabe) oder Symbol (Ereignis).
struct WidgetMark: View {
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.theme) private var theme
    let item: WidgetItem
    let size: CGFloat

    var body: some View {
        if item.schedule.kind == .task {
            Button(intent: CompleteItemIntent(itemID: item.id)) {
                Circle()
                    .strokeBorder(Color.list(item.colorHex), lineWidth: size > 22 ? 2 : 1.6)
                    .frame(width: size, height: size)
                    .contentShape(Rectangle().inset(by: -6))
            }
            .buttonStyle(.plain)
            .widgetAccentable()
            .accessibilityLabel(L("„\(item.title)“ als erledigt markieren", "Mark “\(item.title)” as done"))
        } else if mode == .fullColor {
            Image(systemName: item.symbolName)
                .font(.system(size: size * 0.52, weight: .semibold))
                .foregroundStyle(theme.card)
                .frame(width: size, height: size)
                .background(Color.list(item.colorHex), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
                .accessibilityHidden(true)
        } else {
            // Einfarbig getönte Startseite: Eine gefüllte Kachel würde das Symbol verdecken.
            Image(systemName: item.symbolName)
                .font(.system(size: size * 0.72, weight: .semibold))
                .frame(width: size, height: size)
                .widgetAccentable()
                .accessibilityHidden(true)
        }
    }
}

/// Kopfzeile: Sanduhr, Titel, rechts eine Angabe.
struct WidgetHeader: View {
    @Environment(\.theme) private var theme
    let title: String
    let symbol: String
    var detail = ""
    var tint: Color?

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .imageScale(.small)
                .accessibilityHidden(true)
            Text(title)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(detail)
                .font(.caption)
                .fontWeight(.regular)
                .monospacedDigit()
                .foregroundStyle(tint ?? theme.ink2)
                .lineLimit(1)
        }
        .font(.subheadline.weight(.bold))
        .foregroundStyle(tint ?? theme.accent)
        .widgetAccentable()
        .accessibilityElement(children: .combine)
    }
}

/// Restzeit in Listen: Zahl kräftig, Einheit klein.
struct WidgetValue: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    var font: Font = .subheadline
    var unitFont: Font = .caption

    var body: some View {
        if info.state != .unscheduled {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(info.short.value)
                    .font(font.weight(.semibold))
                    .foregroundStyle(theme.tint(info.state))
                if !info.short.unit.isEmpty {
                    Text(info.short.unit)
                        .font(unitFont)
                        .foregroundStyle(theme.ink2)
                }
            }
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
    }
}

/// Großer Restzeit-Wert mit Einheit – oder laufender Countdown für heutige Termine mit Uhrzeit.
struct CountdownValueView: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    var valueSize: CGFloat = 36

    var body: some View {
        if info.showsTimer {
            Text(timerInterval: info.now...info.due, countsDown: true)
                .font(.system(size: valueSize * 0.8, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(theme.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        } else if info.state == .unscheduled {
            Text(AppText.noDate)
                .font(.headline)
                .foregroundStyle(theme.ink2)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(info.badge.value)
                    .font(.system(size: info.badge.unit.isEmpty ? valueSize * 0.8 : valueSize, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.tint(info.state))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !info.badge.unit.isEmpty {
                    Text(info.badge.unit)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.ink2)
                        .lineLimit(1)
                }
            }
        }
    }
}

/// Hinweis statt Inhalt (keine Einträge, kein Zugriff …).
struct WidgetMessageView: View {
    enum Reason {
        /// Es gibt nichts Offenes.
        case empty
        /// Der gewählte Eintrag ist erledigt oder gelöscht.
        case missing
        /// Keine App Group – Widgets sehen keine Daten.
        case unavailable
    }

    @Environment(\.widgetFamily) private var family
    @Environment(\.theme) private var theme
    let reason: Reason
    var onMain = false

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
            VStack(alignment: .leading, spacing: 5) {
                Image(systemName: symbol)
                    .font(.title2.weight(.medium))
                    .foregroundStyle(onMain ? theme.sand : theme.accent)
                    .widgetAccentable()
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(onMain ? theme.onMain : theme.ink)
                    .lineLimit(2)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(onMain ? theme.onMain.opacity(0.85) : theme.ink2)
                    .lineLimit(4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var symbol: String {
        switch reason {
        case .empty: return "checkmark.circle"
        case .missing: return "questionmark.circle"
        case .unavailable: return "square.grid.2x2"
        }
    }

    private var title: String {
        switch reason {
        case .empty: return L("Alles erledigt", "All done")
        case .missing: return L("Nicht gefunden", "Not found")
        case .unavailable: return L("Widget einrichten", "Set up widget")
        }
    }

    private var message: String {
        switch reason {
        case .empty: return L("Tippe, um etwas einzutragen.", "Tap to add an entry.")
        case .missing: return L("Der Eintrag ist erledigt oder gelöscht. Halte das Widget gedrückt, um einen anderen zu wählen.",
                                "This entry is done or deleted. Touch and hold the widget to choose another.")
        case .unavailable: return L("Wie das geht, steht in der App unter Einstellungen, Widgets.", "The app explains how in Settings, Widgets.")
        }
    }
}

enum WidgetBackdrop {
    /// Kartenfarbe
    case card
    /// Leitfarbe des Themas
    case main
}

private struct WidgetStyle: ViewModifier {
    let backdrop: WidgetBackdrop

    func body(content: Content) -> some View {
        let theme = AppTheme.selected
        content
            .environment(\.theme, theme)
            .environment(\.locale, AppFormat.locale)
            .fontDesign(theme.fontDesign)
            // Auf dem Sperrbildschirm und der getönten Startseite lässt iOS den Hintergrund weg.
            .containerBackground(for: .widget) {
                backdrop == .main ? theme.main : theme.card
            }
    }
}

extension View {
    /// Farben, Sprache und Hintergrund, passend zum Farbthema der App.
    func widgetStyle(_ backdrop: WidgetBackdrop = .card) -> some View {
        modifier(WidgetStyle(backdrop: backdrop))
    }
}

enum WidgetLinks {
    static let overview = URL(string: "restzeit://overview")!
    static let newItem = URL(string: "restzeit://new")!
}
