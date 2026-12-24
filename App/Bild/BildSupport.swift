#if DEBUG
// Nur im Zweig für die Store-Bilder: Kopie aus Widgets/WidgetSupport.swift, damit die App ihre Widgets selbst zeigen kann.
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
        // Tage ab heute, dazu die volle Stunde, sonst ganztägig.
        let entries: [(String, String, String, ItemKind, Int, Int?)] = [
            (L("Wasserfilter wechseln", "Change water filter"), "drop.fill", "#1F8A5B", .task, -2, nil),
            (L("Pflanzen gießen", "Water the plants"), "leaf.fill", "#1F8A5B", .task, 0, nil),
            (L("Geburtstag Anna", "Anna's birthday"), "gift.fill", "#C2305E", .event, 3, nil),
            (L("Zahnarzt-Kontrolle", "Dental check-up"), "cross.case.fill", "#C2305E", .event, 4, 10),
            (L("Rauchmelder testen", "Test smoke detectors"), "smoke.fill", "#1F8A5B", .task, 9, nil),
            (L("Urlaub am Meer", "Holiday by the sea"), "beach.umbrella.fill", "#2A7AB8", .event, 13, nil),
            (L("Konzert Stadthalle", "Concert at the city hall"), "music.note", "#5042CE", .event, 21, 20),
            (L("Steuererklärung", "Tax return"), "doc.text.fill", "#B4690E", .task, 40, nil)
        ]
        return entries.enumerated().map { index, entry in
            WidgetItem(
                id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012ld", index + 10)) ?? UUID(),
                title: entry.0,
                symbolName: entry.1,
                colorHex: entry.2,
                categoryID: nil,
                isPinned: false,
                schedule: ItemSchedule(
                    kind: entry.3, dueDate: entry.5.map { calendar.date(on: day(entry.4), hour: $0, minute: 0) } ?? day(entry.4),
                    isAllDay: entry.5 == nil, createdAt: day(entry.4 - 30)
                )
            )
        }
    }
}

/// Das Wann in schmalen Spalten: Tag und Uhrzeit, jeweils nur, wenn sie etwas sagen.
struct WhenText {
    var day: String?
    var time: String?

    /// Beides zusammen steht übereinander. So bleibt die Spalte schmal, und dem Titel fehlt kein Platz.
    var isStacked: Bool { day != nil && time != nil }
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
        badge = Countdown.badge(for: schedule, now: now, calendar: calendar, workdays: item.workdays)
        phrase = Countdown.phrase(for: schedule, now: now, calendar: calendar, style: style, workdays: item.workdays)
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

    /// Einheit dazu. „Arbeitstage“ wäre auf dem runden Widget nicht zu lesen.
    var compactUnit: String { countsWorkdays ? L("AT", "WD") : badge.unit }

    /// Die Zahl steht für Arbeitstage.
    private var countsWorkdays: Bool { item.workdays != nil && state == .upcoming && dayDelta > 1 }

    /// Linke Spalte in Listen, das Wann: „Do. 24.“ in den nächsten Tagen, sonst „31. Dez.“, mit Uhrzeit darunter.
    /// Steht rechts schon „Heute“ oder „Morgen“, genügt die Uhrzeit.
    var when: WhenText {
        guard item.schedule.hasDueDate else { return WhenText(day: "-") }
        let time = item.schedule.isAllDay ? nil : AppFormat.dates.time(due)
        if time != nil && (dayDelta == 0 || isTomorrow) { return WhenText(time: time) }
        return WhenText(day: (0...6).contains(dayDelta) ? AppFormat.weekdayAndDay(due) : AppFormat.compactDate(due), time: time)
    }

    private var isTomorrow: Bool { state == .upcoming && dayDelta == 1 }

    /// Für die schmalen Zeilen auf dem Sperrbildschirm. Mit Uhrzeit in den nächsten Tagen „Do. 14:00“, sonst wie `shortText`.
    var glance: String {
        guard state == .upcoming, !item.schedule.isAllDay, dayDelta <= 6 else { return shortText }
        return AppFormat.weekdayAndTime(due)
    }

    /// Rechte Spalte, das Wie-lange-noch: „Heute“, „Morgen“, „12 Tage“, „−3 Tage“.
    var remaining: CountdownBadgeText {
        if state == .unscheduled { return CountdownBadgeText(value: "", unit: "") }
        if dayDelta == 0 { return CountdownBadgeText(value: L("Heute", "Today"), unit: "") }
        return isTomorrow ? CountdownBadgeText(value: L("Morgen", "Tomorrow"), unit: "") : badge
    }

    /// Beides in einer kurzen Zeile für das kleine Widget: „3 Tage überfällig“, „Heute, 17:00“, „In 2 Tagen, 14:00“.
    var line: String {
        let time = item.schedule.isAllDay ? "" : ", " + AppFormat.dates.time(due)
        switch state {
        case .overdue where dayDelta < 0: return L("\(AppText.days(-dayDelta)) überfällig", "\(AppText.days(-dayDelta)) overdue")
        case .overdue: return L("Seit heute überfällig", "Overdue since today")
        case .today: return L("Heute", "Today") + time
        case .upcoming where dayDelta == 1: return L("Morgen", "Tomorrow") + time
        case .upcoming where countsWorkdays: return shortText + time
        case .upcoming: return L("In \(dayDelta) Tagen", "In \(dayDelta) days") + time
        default: return phrase
        }
    }

    /// Skala passend zur Tageszahl: ein Strich je Tag, der noch bleibt.
    func scale(limit: Int) -> TimeScale {
        let start = item.schedule.intervalStart(now: now, calendar: WidgetData.calendar)
        if let region = item.workdays, let scale = RunningTimePlanner.workdayScale(
            for: item.schedule, since: start, now: now, calendar: WidgetData.calendar, limit: limit, region: region
        ) { return scale }
        return TimeScale(
            remaining: TimeInterval(max(0, dayDelta)) * 86_400, elapsed: now.timeIntervalSince(start), limit: limit, usesHours: false
        )
    }
}

// MARK: - Bausteine

/// Kreis zum Abhaken (Aufgabe) oder senkrechter Balken (Ereignis), beides in der Farbe der Liste.
struct WidgetMark: View {
    let item: WidgetItem
    let size: CGFloat

    var body: some View {
        if item.schedule.kind == .task {
            Button(intent: CompleteItemIntent(itemID: item.id)) {
                Circle()
                    .strokeBorder(Color.list(item.colorHex), lineWidth: 1.5)
                    .frame(width: size, height: size)
                    .contentShape(Rectangle().inset(by: -8))
            }
            .buttonStyle(.plain)
            .widgetAccentable()
            .accessibilityLabel(L("„\(item.title)“ als erledigt markieren", "Mark “\(item.title)” as done"))
        } else {
            RoundedRectangle(cornerRadius: 1.75)
                .fill(Color.list(item.colorHex))
                .frame(width: 3.5, height: size)
                .frame(width: size)
                .widgetAccentable()
                .accessibilityHidden(true)
        }
    }
}

/// Kopfzeile: links der Titel, rechts eine Angabe.
struct WidgetHeader: View {
    @Environment(\.theme) private var theme
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.ink)
                .widgetAccentable()
            Spacer(minLength: 0)
            Text(detail)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(theme.ink2)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}

/// Feine Trennlinie. Durchscheinend, damit sie auch auf der getönten Startseite zurücktritt.
struct WidgetRule: View {
    @Environment(\.theme) private var theme

    var body: some View {
        Rectangle()
            .fill(theme.ink.opacity(0.14))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// Rechte Spalte in Listen: Zahl kräftig, Einheit klein.
struct WidgetValue: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo

    var body: some View {
        let value = info.remaining
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value.value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.tint(info.state))
            if !value.unit.isEmpty {
                Text(value.unit)
                    .font(.caption)
                    .foregroundStyle(info.state == .overdue ? theme.over : theme.ink2)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
    }
}

/// Große Zahl mit Einheit oder laufender Countdown für heutige Termine mit Uhrzeit.
struct CountdownValueView: View {
    @Environment(\.theme) private var theme
    let info: CountdownInfo
    let valueSize: CGFloat

    var body: some View {
        if info.showsTimer {
            Text(timerInterval: info.now...info.due, countsDown: true)
                .font(.system(size: valueSize * 0.8, weight: .semibold))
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
                    .font(.system(size: info.badge.unit.isEmpty ? valueSize * 0.8 : valueSize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.tint(info.state))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !info.badge.unit.isEmpty {
                    Text(info.badge.unit)
                        .font(.subheadline.weight(.medium))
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

    @Environment(\.bildFamilie) private var family
    @Environment(\.theme) private var theme
    let reason: Reason
    /// Auf der Farbfläche statt auf der Karte.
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
                Text(title)
                    .font(.headline)
                    .foregroundStyle(onMain ? theme.onMain : theme.ink)
                    .lineLimit(2)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(onMain ? theme.onMain.opacity(0.8) : theme.ink2)
                    .lineLimit(5)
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
        case .unavailable: return L("Wie das geht, steht in der App unter Einstellungen, Hilfe und Info.", "The app explains how in Settings, Help and info.")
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
            // Mehr Schrift als Fläche: Darüber bliebe von jeder Zeile nur der Anfang.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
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
#endif
