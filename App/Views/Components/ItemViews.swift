import RestzeitCore
import SwiftData
import SwiftUI

// MARK: - Zeile

/// Zeile in Listen (Übersicht, Kalender). Aufgaben tragen links einen Kreis zum Abhaken,
/// Ereignisse ein Symbol. Rechts steht immer an derselben Stelle die Restzeit.
struct EntryRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.workdays) private var workdays
    let item: CountdownItem
    let now: Date
    var style: CountdownStyle = .days
    /// Bei künftigen Terminen einer Serie im Kalender gibt es nichts abzuhaken.
    var canComplete = true

    var body: some View {
        let schedule = item.schedule
        return HStack(alignment: .center, spacing: 12) {
            EntryMark(item: item, canComplete: canComplete)
            VStack(alignment: .leading, spacing: 2) {
                EntryTitle(item: item)
                EntryMeta(item: item, now: now)
                if let phrase = detailedPhrase(schedule) {
                    Text(phrase)
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                }
                if typeSize.isAccessibilitySize {
                    RestValue(schedule: schedule, now: now, workdays: item.workdays(in: workdays))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                RestValue(schedule: schedule, now: now, workdays: item.workdays(in: workdays))
            }
        }
    }

    /// „In 1 Jahr, 1 Monat und 16 Tagen“ – nur mit der ausführlichen Darstellung und bei größerem Abstand.
    private func detailedPhrase(_ schedule: ItemSchedule) -> String? {
        guard style == .detailed, schedule.hasDueDate,
              abs(schedule.dayDelta(now: now, calendar: AppFormat.calendar)) >= 30, !schedule.isCompleted else { return nil }
        return Countdown.phrase(for: schedule, now: now, calendar: AppFormat.calendar, style: .detailed)
    }
}

/// Titel mit Prioritätszeichen.
struct EntryTitle: View {
    @Environment(\.theme) private var theme
    let item: CountdownItem

    var body: some View {
        text
            .font(.body.weight(.semibold))
            .foregroundStyle(item.isCompleted ? theme.ink2 : theme.ink)
            .strikethrough(item.isCompleted, color: theme.ink2)
            .lineLimit(2)
    }

    private var text: Text {
        guard item.priority != .none, !item.isCompleted else { return Text(item.title) }
        return Text("\(item.priority.marks) ").foregroundStyle(theme.over) + Text(item.title)
    }
}

/// Kleine Zeile unter dem Titel: Symbol, Termin, Rhythmus, Liste, Ort.
struct EntryMeta: View {
    @Environment(\.theme) private var theme
    let item: CountdownItem
    let now: Date

    var body: some View {
        let parts = self.parts
        if !parts.isEmpty {
            HStack(spacing: 5) {
                if item.kind == .task {
                    Image(systemName: item.symbolName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.list(item.displayColorHex))
                        .accessibilityHidden(true)
                }
                Text(parts.joined(separator: " · "))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .font(.footnote)
            .foregroundStyle(theme.ink2)
        }
    }

    private var parts: [String] {
        let schedule = item.schedule
        var result: [String] = []
        if schedule.hasDueDate {
            let due = schedule.effectiveDueDate(now: now, calendar: AppFormat.calendar)
            result.append(AppFormat.listDate(due, isAllDay: schedule.isAllDay, now: now))
        }
        if schedule.rule.isRepeating { result.append(AppText.ruleDescription(schedule.rule)) }
        if let name = item.category?.name, !name.isEmpty { result.append(name) }
        if !item.location.isEmpty { result.append(item.location) }
        if !item.checklistRaw.isEmpty {
            let entries = Checklist.decode(item.checklistRaw)
            result.append("\(entries.filter(\.isDone).count)/\(entries.count)")
        }
        return result
    }
}

/// Kreis (Aufgabe) oder Symbol (Ereignis) am Anfang der Zeile.
struct EntryMark: View {
    let item: CountdownItem
    var canComplete = true
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 24

    var body: some View {
        if item.kind == .task {
            CompleteButton(item: item, size: size)
                .disabled(!canComplete)
                .opacity(canComplete ? 1 : 0.35)
        } else {
            ItemIcon(symbol: item.symbolName, colorHex: item.displayColorHex, size: size)
        }
    }
}

/// Kreis zum Abhaken einer Aufgabe.
struct CompleteButton: View {
    let item: CountdownItem
    var size: CGFloat = 24
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @State private var isChecking = false

    var body: some View {
        let isDone = isChecking || item.isCompleted
        Button {
            guard !isChecking else { return }
            if item.isCompleted {
                ItemActions.setArchived(item, false, in: context)
                return
            }
            isChecking = true
            let target = item
            let context = self.context
            let toasts = self.toasts
            Task {
                // Das Häkchen kurz stehen lassen, bevor die Zeile weiterrückt.
                try? await Task.sleep(for: .milliseconds(380))
                ItemFeedback.complete(target, context: context, toasts: toasts)
                isChecking = false
            }
        } label: {
            ZStack {
                Circle().strokeBorder(Color.list(item.displayColorHex), lineWidth: 1.75)
                Circle().fill(Color.list(item.displayColorHex)).opacity(isDone ? 1 : 0)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(theme.card)
                    .scaleEffect(isDone ? 1 : 0.4)
                    .opacity(isDone ? 1 : 0)
            }
            .frame(width: size, height: size)
            .frame(minWidth: 32, minHeight: 40)
            .contentShape(Rectangle())
            .animation(.snappy(duration: 0.2), value: isDone)
        }
        .buttonStyle(.borderless)
        // Die Trefferfläche ist größer als der Kreis; der Titel bleibt trotzdem bündig.
        .padding(.horizontal, (size - 32) / 2)
        .sensoryFeedback(.success, trigger: isChecking) { _, newValue in newValue }
        .accessibilityLabel(item.isCompleted ? L("Wieder öffnen", "Reopen") : L("Als erledigt markieren", "Mark as done"))
    }
}

private struct WorkdaysKey: EnvironmentKey {
    static let defaultValue: HolidayRegion? = nil
}

extension EnvironmentValues {
    /// Feiertage, wenn im Bereich Arbeit nur Arbeitstage zählen, sonst `nil`. Gesetzt in `RootView`.
    var workdays: HolidayRegion? {
        get { self[WorkdaysKey.self] }
        set { self[WorkdaysKey.self] = newValue }
    }
}

/// Restzeit rechts in der Zeile: große Zahl mit Einheit, „Heute“, „Morgen“ oder eine Uhrzeit.
struct RestValue: View {
    @Environment(\.theme) private var theme
    let schedule: ItemSchedule
    let now: Date
    /// Nur Arbeitstage zählen.
    var workdays: HolidayRegion?

    var body: some View {
        let calendar = AppFormat.calendar
        let state = schedule.state(now: now, calendar: calendar)
        let text = RestText(schedule: schedule, now: now, workdays: workdays)
        VStack(alignment: .trailing, spacing: 0) {
            Text(text.value)
                .font(text.unit.isEmpty ? .callout.weight(.semibold) : .title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(theme.tint(state))
                .contentTransition(.numericText())
            if !text.unit.isEmpty {
                Text(text.unit)
                    .font(.caption)
                    .foregroundStyle(theme.ink2)
            }
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Countdown.phrase(for: schedule, now: now, calendar: calendar, workdays: workdays))
    }
}

/// Kürzeste Form der Restzeit, gemeinsam für Listen und Widgets.
struct RestText {
    var value: String
    var unit: String

    init(schedule: ItemSchedule, now: Date, workdays: HolidayRegion? = nil) {
        let calendar = AppFormat.calendar
        let state = schedule.state(now: now, calendar: calendar)
        let badge = Countdown.badge(for: schedule, now: now, calendar: calendar, workdays: workdays)
        value = badge.value
        unit = badge.unit
        switch state {
        case .unscheduled:
            value = ""
        case .completed:
            value = "✓"
            unit = ""
        case .today where !schedule.isAllDay:
            value = AppFormat.dates.time(schedule.effectiveDueDate(now: now, calendar: calendar))
            unit = ""
        case .upcoming where schedule.dayDelta(now: now, calendar: calendar) == 1:
            value = L("Morgen", "Tomorrow")
            unit = ""
        default:
            break
        }
    }
}

/// Fortschrittsring (verstrichener Anteil des Intervalls).
struct ProgressRing: View {
    let progress: Double
    let tint: Color
    var track: Color?
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(track ?? tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityElement()
        .accessibilityLabel(L("Fortschritt", "Progress"))
        .accessibilityValue(L("\(Int((progress * 100).rounded())) Prozent", "\(Int((progress * 100).rounded())) percent"))
    }
}

// MARK: - Aktionen

/// Aktionen mit Rückmeldung und „Rückgängig“.
@MainActor
enum ItemFeedback {
    /// Sagt nach dem Anlegen, was eingetragen wurde, und nimmt es auf Wunsch zurück, etwa nach einem Hörfehler.
    static func added(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let id = item.id
        let title = item.title
        toasts.show(L("„\(title)“ hinzugefügt", "“\(title)” added"), systemImage: "plus.circle.fill", actionTitle: L("Rückgängig", "Undo")) {
            guard let item = ItemActions.item(with: id, in: context) else { return }
            ItemActions.delete(item, alsoInCalendar: true, keepsCopy: false, in: context)
        }
    }

    static func complete(_ item: CountdownItem, at date: Date = .now, context: ModelContext, toasts: ToastCenter) {
        let title = item.title
        let isAllDay = item.isAllDay
        guard let outcome = ItemActions.complete(item, at: date, in: context) else { return }
        let message: String
        if let next = outcome.nextDueDate {
            let nextText = AppFormat.listDate(next, isAllDay: isAllDay)
            message = L("Erledigt · nächster Termin \(nextText)", "Done · next date \(nextText)")
        } else {
            message = L("„\(title)“ erledigt", "“\(title)” done")
        }
        toasts.show(message, actionTitle: L("Rückgängig", "Undo")) {
            ItemActions.undoLastCompletion(item, in: context)
        }
    }

    /// Ereignisse lassen sich abhaken, indem sie ins Archiv wandern (im Kalender steht dann ein ✓ davor).
    static func archive(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let title = item.title
        ItemActions.setArchived(item, true, in: context)
        toasts.show(L("„\(title)“ abgehakt", "“\(title)” checked off"), actionTitle: L("Rückgängig", "Undo")) {
            ItemActions.setArchived(item, false, in: context)
        }
    }

    static func skip(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let isAllDay = item.isAllDay
        guard let next = ItemActions.skip(item, in: context) else { return }
        let nextText = AppFormat.listDate(next, isAllDay: isAllDay)
        toasts.show(
            L("Übersprungen · nächster Termin \(nextText)", "Skipped · next date \(nextText)"),
            systemImage: "forward.fill",
            actionTitle: L("Rückgängig", "Undo")
        ) {
            ItemActions.undoLastCompletion(item, in: context)
        }
    }

    static func postpone(_ item: CountdownItem, to date: Date, context: ModelContext, toasts: ToastCenter) {
        let before = [item.id: item.schedule]
        let hadDate = item.hasDueDate
        ItemActions.postpone(item, to: date, in: context)
        let text = AppFormat.listDate(item.dueDate, isAllDay: item.isAllDay)
        toasts.show(
            hadDate ? L("Verschoben auf \(text)", "Moved to \(text)") : L("Termin festgelegt: \(text)", "Date set: \(text)"),
            systemImage: "calendar", actionTitle: L("Rückgängig", "Undo")
        ) {
            ItemActions.resetSchedules(before, in: context)
        }
    }

    /// „Alles auf heute“ bei „Überfällig“.
    static func moveToToday(_ items: [CountdownItem], context: ModelContext, toasts: ToastCenter) {
        let now = Date.now, calendar = AppFormat.calendar
        let before = Dictionary(items.map { ($0.id, $0.schedule) }, uniquingKeysWith: { first, _ in first })
        guard !before.isEmpty else { return }
        ItemActions.postpone(items.map { ($0, PostponePlanner.date(in: 0, for: $0.schedule, now: now, calendar: calendar)) }, in: context)
        toasts.show(
            before.count == 1 ? L("1 Aufgabe auf heute verschoben", "1 task moved to today")
                : L("\(before.count) Aufgaben auf heute verschoben", "\(before.count) tasks moved to today"),
            systemImage: "calendar", actionTitle: L("Rückgängig", "Undo")
        ) {
            ItemActions.resetSchedules(before, in: context)
        }
    }

    /// Löscht sofort – oder fragt nach, ob ein verknüpfter Termin auch im Kalender verschwinden soll.
    /// Kopien im eigenen Kalender „Restzeit“ gehen ohne Rückfrage mit.
    static func delete(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let mirror = MirrorService.shared
        if item.isMirrored && mirror.isConfigured && !mirror.isOwnCopy(item) {
            DeletionPrompt.shared.item = item
        } else {
            deleteNow(item, alsoInCalendar: mirror.isOwnCopy(item), context: context, toasts: toasts)
        }
    }

    static func deleteNow(_ item: CountdownItem, alsoInCalendar: Bool, context: ModelContext, toasts: ToastCenter) {
        let record = item.record
        let title = item.title
        let isOwnCopy = MirrorService.shared.isOwnCopy(item)
        ItemActions.delete(item, alsoInCalendar: alsoInCalendar, in: context)
        let message = L("„\(title)“ gelöscht", "“\(title)” deleted")
        // Fremde Termine kämen ohne Gäste und Anhänge zurück. Das geht nur bewusst unter „Zuletzt gelöscht“.
        guard !alsoInCalendar || isOwnCopy else {
            toasts.show(message, systemImage: "trash.fill")
            return
        }
        toasts.show(message, systemImage: "trash.fill", actionTitle: L("Rückgängig", "Undo")) {
            ItemActions.reinsert(record, in: context)
        }
    }

    static func togglePin(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        ItemActions.togglePin(item, in: context)
        toasts.show(
            item.isPinned ? L("Angeheftet", "Pinned") : L("Nicht mehr angeheftet", "Unpinned"),
            systemImage: item.isPinned ? "pin.fill" : "pin.slash"
        )
    }
}

/// Merkt sich den Eintrag, zu dem nachgefragt wird (Dialog in `RootView`).
@MainActor
@Observable
final class DeletionPrompt {
    static let shared = DeletionPrompt()
    var item: CountdownItem?

    var isPresented: Bool {
        get { item != nil }
        set { if !newValue { item = nil } }
    }
}

/// „Verschieben“ mit den üblichen Tagen, sonst ein beliebiges Datum. Untermenü im Kontextmenü, in der Detailansicht eine Zeile.
struct PostponeMenu: View {
    let item: CountdownItem
    @Environment(\.modelContext) private var context
    @Environment(\.workdays) private var workdays
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        let schedule = item.schedule
        let choices = PostponePlanner.choices(
            for: schedule, now: .now, calendar: AppFormat.calendar, skipsWeekend: item.workdays(in: workdays) != nil
        )
        Menu {
            ForEach(choices) { choice in
                Button {
                    ItemFeedback.postpone(item, to: choice.date, context: context, toasts: toasts)
                } label: {
                    Text(choice.target.title)
                    Text(AppFormat.listDate(choice.date, isAllDay: schedule.isAllDay || !schedule.hasDueDate))
                }
            }
            Divider()
            Button {
                router.postponing = item
            } label: {
                Label(L("Datum wählen …", "Pick a date …"), systemImage: "calendar")
            }
        } label: {
            Label(schedule.hasDueDate ? L("Verschieben", "Postpone") : L("Termin festlegen", "Set a date"), systemImage: "calendar.badge.clock")
        }
    }
}

/// „Datum wählen …“ aus dem Menü „Verschieben“.
struct PostponeSheet: View {
    let item: CountdownItem
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        DateChoiceSheet(
            title: item.hasDueDate ? L("Verschieben auf", "Postpone to") : L("Termin festlegen", "Set a date"),
            confirmTitle: L("Übernehmen", "Apply"),
            initialDate: AppFormat.calendar.date(byAdding: .day, value: 1, to: item.hasDueDate ? max(item.dueDate, .now) : .now) ?? .now,
            range: Date.now...,
            includesTime: !item.isAllDay
        ) { date in
            ItemFeedback.postpone(item, to: date, context: context, toasts: toasts)
        }
    }
}

/// Kontextmenü für Einträge (Übersicht und Kalender).
struct ItemContextMenu: View {
    let item: CountdownItem
    let onEdit: () -> Void
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        Button {
            onEdit()
        } label: {
            Label(L("Bearbeiten", "Edit"), systemImage: "pencil")
        }
        if !item.isCompleted {
            if item.kind == .task {
                Button {
                    ItemFeedback.complete(item, context: context, toasts: toasts)
                } label: {
                    Label(L("Erledigt", "Done"), systemImage: "checkmark.circle")
                }
                PostponeMenu(item: item)
                if item.rule.isRepeating {
                    Button {
                        ItemFeedback.skip(item, context: context, toasts: toasts)
                    } label: {
                        Label(L("Termin überspringen", "Skip this date"), systemImage: "forward")
                    }
                }
            } else if !item.rule.isRepeating {
                Button {
                    ItemFeedback.archive(item, context: context, toasts: toasts)
                } label: {
                    Label(L("Abhaken", "Check off"), systemImage: "checkmark.circle")
                }
            }
        }
        Button {
            ItemFeedback.togglePin(item, context: context, toasts: toasts)
        } label: {
            Label(item.isPinned ? L("Nicht mehr anheften", "Unpin") : L("Anheften", "Pin"), systemImage: item.isPinned ? "pin.slash" : "pin")
        }
        Button {
            ItemActions.duplicate(item, in: context)
            toasts.show(L("Kopie erstellt", "Copy created"), systemImage: "plus.square.on.square")
        } label: {
            Label(L("Duplizieren", "Duplicate"), systemImage: "plus.square.on.square")
        }
        Divider()
        Button(role: .destructive) {
            ItemFeedback.delete(item, context: context, toasts: toasts)
        } label: {
            Label(L("Löschen", "Delete"), systemImage: "trash")
        }
    }
}

/// Antippbare Zeile mit Wischgesten und Kontextmenü.
struct EntryLink: View {
    let item: CountdownItem
    let now: Date
    var style: CountdownStyle = .days
    let onEdit: (CountdownItem) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        // Der Pfeil am Zeilenende entfällt, damit die Restzeiten bündig stehen.
        ZStack {
            NavigationLink(value: Route.item(item.id)) { EmptyView() }
                .opacity(0)
            EntryRow(item: item, now: now, style: style)
        }
        .gridRow()
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if !item.isCompleted && (item.kind == .task || !item.rule.isRepeating) {
                Button {
                    if item.kind == .task {
                        ItemFeedback.complete(item, context: context, toasts: toasts)
                    } else {
                        ItemFeedback.archive(item, context: context, toasts: toasts)
                    }
                } label: {
                    Label(L("Erledigt", "Done"), systemImage: "checkmark")
                }
                .tint(theme.good)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                ItemFeedback.delete(item, context: context, toasts: toasts)
            } label: {
                Label(L("Löschen", "Delete"), systemImage: "trash")
            }
            Button {
                ItemFeedback.togglePin(item, context: context, toasts: toasts)
            } label: {
                Label(item.isPinned ? L("Lösen", "Unpin") : L("Anheften", "Pin"), systemImage: item.isPinned ? "pin.slash" : "pin")
            }
            .tint(theme.main)
        }
        .contextMenu {
            ItemContextMenu(item: item) { onEdit(item) }
        }
    }
}
