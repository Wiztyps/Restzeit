import EventKit
import EventKitUI
import RestzeitCore
import SwiftData
import SwiftUI
import UIKit

/// Lädt einen Eintrag anhand seiner ID (für Navigation und Deep Links).
struct ItemDetailLoader: View {
    @Query private var matches: [CountdownItem]

    init(itemID: UUID) {
        _matches = Query(filter: #Predicate<CountdownItem> { $0.id == itemID })
    }

    var body: some View {
        if let item = matches.first, !item.isDeleted {
            ItemDetailView(item: item)
        } else {
            ContentUnavailableView(
                L("Eintrag nicht gefunden", "Entry not found"),
                systemImage: "questionmark.circle",
                description: Text(L("Der Eintrag wurde gelöscht.", "This entry was deleted."))
            )
        }
    }
}

private enum DetailSheet: String, Identifiable {
    case edit
    case completeAt
    case postpone
    case addToCalendar

    var id: String { rawValue }
}

struct ItemDetailView: View {
    let item: CountdownItem

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Environment(MirrorService.self) private var mirror
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue

    @State private var sheet: DetailSheet?
    @State private var showDeleteConfirmation = false

    private var calendar: Calendar { AppFormat.calendar }

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let now = timeline.date
            List {
                Group {
                    Section {
                        DetailHero(item: item, now: now, style: CountdownStyle(rawValue: styleRaw) ?? .days)
                            .bareRow(top: 4, bottom: 4)
                    }
                    actionSection(now: now)
                    checklistSection
                    infoSection
                    notesSection
                    scheduleSection(now: now)
                    upcomingSection(now: now)
                    historySection
                    Section {
                        Button(L("Eintrag löschen", "Delete entry"), role: .destructive) {
                            if item.isMirrored && mirror.isConfigured { deleteAndClose() } else { showDeleteConfirmation = true }
                        }
                    }
                }
                .themedRows()
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(14)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .themedList()
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .sheet(item: $sheet) { sheetContent($0) }
        .confirmationDialog(
            L("„\(item.title)“ löschen?", "Delete “\(item.title)”?"),
            isPresented: $showDeleteConfirmation, titleVisibility: .visible
        ) {
            Button(L("Löschen", "Delete"), role: .destructive) { deleteAndClose() }
        } message: {
            Text(L("Der Verlauf wird ebenfalls gelöscht.", "Its history will be deleted as well."))
        }
    }

    // MARK: Aktionen

    @ViewBuilder
    private func actionSection(now: Date) -> some View {
        if item.isCompleted {
            Section {
                Button {
                    ItemActions.setArchived(item, false, in: context)
                    toasts.show(L("Wieder geöffnet", "Reopened"), systemImage: "arrow.uturn.backward")
                } label: {
                    Label(L("Wieder öffnen", "Reopen"), systemImage: "arrow.uturn.backward")
                }
            } footer: {
                if let completedAt = item.completedAt {
                    let date = AppFormat.dates.medium(completedAt)
                    Text(L("Erledigt am \(date).", "Done on \(date)."))
                }
            }
        } else if item.kind == .task {
            taskActions(now: now)
        } else if !item.rule.isRepeating {
            Section {
                Button {
                    ItemFeedback.archive(item, context: context, toasts: toasts)
                } label: {
                    Label(L("Abhaken", "Check off"), systemImage: "checkmark")
                }
            }
        }
    }

    private func taskActions(now: Date) -> some View {
        let schedule = item.schedule
        return Section {
            Button(L("Erledigt", "Done")) {
                ItemFeedback.complete(item, context: context, toasts: toasts)
            }
            .buttonStyle(MainButtonStyle())
            .bareRow(bottom: 10)
            Button {
                sheet = .completeAt
            } label: {
                Label(L("An einem anderen Tag erledigt", "Done on another day"), systemImage: "calendar.badge.checkmark")
            }
            if schedule.rule.isRepeating {
                Button {
                    ItemFeedback.skip(item, context: context, toasts: toasts)
                } label: {
                    Label(L("Termin überspringen", "Skip this date"), systemImage: "forward")
                }
            }
            Button {
                sheet = .postpone
            } label: {
                Label(schedule.hasDueDate ? L("Verschieben", "Postpone") : L("Termin festlegen", "Set a date"), systemImage: "calendar.badge.clock")
            }
            let missed = schedule.missedOccurrences(now: now, calendar: calendar)
            if missed > 0 {
                Button {
                    ItemActions.catchUp(item, in: context)
                    toasts.show(L("Auf den nächsten Termin gesprungen", "Jumped to the next date"), systemImage: "forward.end")
                } label: {
                    Label(
                        missed == 1
                            ? L("1 verpassten Termin überspringen", "Skip 1 missed date")
                            : L("\(missed) verpasste Termine überspringen", "Skip \(missed) missed dates"),
                        systemImage: "forward.end"
                    )
                }
            }
        } footer: {
            if let next = schedule.nextDueIfCompleted(at: now, calendar: calendar) {
                let text = AppFormat.dates.dueText(next, isAllDay: schedule.isAllDay)
                Text(L("Heute erledigt heißt: nächster Termin am \(text).", "If done today, the next date is \(text)."))
            }
        }
    }

    // MARK: Angaben

    @ViewBuilder
    private var checklistSection: some View {
        let entries = Checklist.decode(item.checklistRaw)
        if !entries.isEmpty {
            Section {
                ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                    Button {
                        var changed = entries
                        changed[index].isDone.toggle()
                        ItemActions.setChecklist(changed, of: item, in: context)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: entry.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(entry.isDone ? theme.good : theme.ink2)
                            Text(entry.text)
                                .foregroundStyle(entry.isDone ? theme.ink2 : theme.ink)
                                .strikethrough(entry.isDone, color: theme.ink2)
                        }
                    }
                    .accessibilityValue(entry.isDone ? L("Erledigt", "Done") : L("Offen", "Open"))
                }
            } header: {
                SectionTitle(title: L("Unterliste", "Checklist"), detail: "\(entries.filter(\.isDone).count)/\(entries.count)")
            }
        }
    }

    @ViewBuilder
    private var infoSection: some View {
        let hasInfo = !item.location.isEmpty || !item.link.isEmpty || !item.contact.isEmpty || item.priority != .none || item.durationMinutes > 0
        if hasInfo {
            Section {
                if !item.location.isEmpty {
                    InfoLink(symbol: "mappin.and.ellipse", text: item.location, url: DetailLinks.map(item.location),
                             hint: L("In Karten öffnen", "Open in Maps"))
                }
                if !item.link.isEmpty {
                    InfoLink(symbol: "link", text: item.link, url: DetailLinks.web(item.link), hint: L("Link öffnen", "Open link"))
                }
                if !item.contact.isEmpty {
                    InfoLink(symbol: DetailLinks.contactSymbol(item.contact), text: item.contact, url: DetailLinks.contact(item.contact),
                             hint: L("Kontakt aufnehmen", "Get in touch"))
                }
                if item.durationMinutes > 0 {
                    InfoLink(symbol: "clock", text: AppText.length(minutes: item.durationMinutes), url: nil, hint: "")
                }
                if item.priority != .none {
                    InfoLink(symbol: "flag", text: L("Priorität \(AppText.priorityName(item.priority).lowercased())",
                                                     "\(AppText.priorityName(item.priority)) priority"), url: nil, hint: "")
                }
            } header: {
                SectionTitle(title: L("Angaben", "Details"))
            }
        }
    }

    @ViewBuilder
    private var notesSection: some View {
        if !item.notes.isEmpty {
            Section {
                Text(item.notes)
                    .foregroundStyle(theme.ink)
                    .textSelection(.enabled)
            } header: {
                SectionTitle(title: L("Notizen", "Notes"))
            }
        }
    }

    private func scheduleSection(now: Date) -> some View {
        let schedule = item.schedule
        return Section {
            if schedule.rule.isRepeating {
                LabeledContent(L("Wiederholung", "Repeats"), value: AppText.ruleDescription(schedule.rule))
            }
            if schedule.rule.mode == .fixed && item.kind == .event
                && calendar.dayDistance(from: schedule.anchorDate, to: schedule.effectiveDueDate(now: now, calendar: calendar)) > 0 {
                LabeledContent(L("Erstes Mal", "First time"), value: AppFormat.dates.medium(schedule.anchorDate))
            }
            if let last = schedule.lastCompletedAt {
                LabeledContent(L("Zuletzt erledigt", "Last done"), value: AppFormat.dates.medium(last))
            }
            if schedule.hasDueDate {
                LabeledContent(L("Mitteilungen", "Notifications"), value: ReminderPresets.summary(for: item.reminderOffsets, isAllDay: item.isAllDay))
            }
            if let kind = MirrorKey.kind(of: item.sourceIdentifier), mirror.isConfigured {
                LabeledContent(L("Verknüpft mit", "Linked to"), value: item.sourceName ?? (kind == .reminder ? L("Erinnerungen", "Reminders") : L("Kalender", "Calendar")))
            }
            LabeledContent(L("Angelegt", "Created"), value: AppFormat.dates.medium(item.createdAt))
        } header: {
            SectionTitle(title: L("Termin", "Schedule"))
        }
    }

    @ViewBuilder
    private func upcomingSection(now: Date) -> some View {
        let dates = item.schedule.upcomingDates(count: 6, now: now, calendar: calendar)
        if dates.count > 1 {
            Section {
                ForEach(dates, id: \.self) { date in
                    HStack {
                        Text(AppFormat.dates.dueText(date, isAllDay: item.isAllDay))
                        Spacer()
                        Text(AppText.relativeDays(calendar.dayDistance(from: now, to: date)))
                            .foregroundStyle(theme.ink2)
                            .monospacedDigit()
                    }
                    .font(.subheadline)
                }
            } header: {
                SectionTitle(title: L("Nächste Termine", "Upcoming dates"))
            }
        }
    }

    // MARK: Verlauf

    @ViewBuilder
    private var historySection: some View {
        let history = item.history
        if !history.isEmpty {
            let done = history.filter { !$0.wasSkipped }
            let rated = done.filter(\.hadDueDate)
            let onTime = rated.filter { calendar.dayDistance(from: $0.dueDate, to: $0.completedAt) <= 0 }.count
            Section {
                ForEach(history.prefix(30)) { HistoryRow(record: $0) }
                Button {
                    if ItemActions.undoLastCompletion(item, in: context) {
                        toasts.show(L("Letzten Eintrag zurückgenommen", "Last entry undone"), systemImage: "arrow.uturn.backward")
                    }
                } label: {
                    Label(L("Letzten Eintrag zurücknehmen", "Undo last entry"), systemImage: "arrow.uturn.backward")
                }
            } header: {
                SectionTitle(title: L("Verlauf", "History"))
            } footer: {
                if !rated.isEmpty {
                    let share = Int((Double(onTime) / Double(rated.count) * 100).rounded())
                    Text(L("\(done.count)-mal erledigt, \(share) % pünktlich", "Done \(done.count) times, \(share)% on time"))
                }
            }
        }
    }

    // MARK: Leiste und Blätter

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(L("Bearbeiten", "Edit")) { sheet = .edit }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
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
                if item.hasDueDate && !item.isMirrored {
                    Button {
                        sheet = .addToCalendar
                    } label: {
                        Label(L("In Kalender eintragen", "Add to Calendar"), systemImage: "calendar.badge.plus")
                    }
                }
                ShareLink(item: shareText) {
                    Label(L("Teilen", "Share"), systemImage: "square.and.arrow.up")
                }
            } label: {
                Label(L("Mehr", "More"), systemImage: "ellipsis.circle")
            }
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: DetailSheet) -> some View {
        switch sheet {
        case .edit:
            ItemEditorView(item: item)
        case .completeAt:
            DateChoiceSheet(
                title: L("Erledigt am", "Done on"),
                confirmTitle: L("Erledigen", "Done"),
                initialDate: .now,
                range: ...Date.now,
                includesTime: false
            ) { date in
                let completion = calendar.isDateInToday(date) ? Date.now : calendar.noon(of: date)
                ItemFeedback.complete(item, at: completion, context: context, toasts: toasts)
            }
        case .postpone:
            DateChoiceSheet(
                title: item.hasDueDate ? L("Verschieben auf", "Postpone to") : L("Termin festlegen", "Set a date"),
                confirmTitle: L("Übernehmen", "Apply"),
                initialDate: calendar.date(byAdding: .day, value: 1, to: item.hasDueDate ? max(item.dueDate, .now) : .now) ?? .now,
                range: Date.now...,
                includesTime: !item.isAllDay
            ) { date in
                ItemActions.postpone(item, to: date, in: context)
                let text = AppFormat.listDate(item.dueDate, isAllDay: item.isAllDay)
                toasts.show(L("Neuer Termin: \(text)", "New date: \(text)"), systemImage: "calendar")
            }
        case .addToCalendar:
            AddToCalendarSheet(item: item) { self.sheet = nil }
                .ignoresSafeArea()
        }
    }

    private var shareText: String {
        let now = Date.now
        let schedule = item.schedule
        guard schedule.hasDueDate else { return item.title }
        let due = AppFormat.dates.dueText(schedule.effectiveDueDate(now: now, calendar: calendar), isAllDay: schedule.isAllDay)
        let phrase = Countdown.phrase(for: schedule, now: now, calendar: calendar)
        let place = item.location.isEmpty ? "" : "\n\(item.location)"
        return "\(item.title): \(phrase) (\(due))\(place)"
    }

    private func deleteAndClose() {
        let target = item
        let context = self.context
        let toasts = self.toasts
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            ItemFeedback.delete(target, context: context, toasts: toasts)
        }
    }
}

// MARK: - Kopfbereich

/// Große Restzeit mit Sanduhr.
private struct DetailHero: View {
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    let item: CountdownItem
    let now: Date
    let style: CountdownStyle

    var body: some View {
        let schedule = item.schedule
        let calendar = AppFormat.calendar
        let state = schedule.state(now: now, calendar: calendar)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.onMain.opacity(0.86))
                    Text(item.title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(theme.onMain)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if schedule.hasDueDate && state != .completed && !typeSize.isAccessibilitySize {
                    HourglassView(level: level(schedule, state: state, calendar: calendar),
                                  frameColor: theme.onMain, glassColor: theme.main2, sandColor: theme.sand)
                        .frame(height: 82)
                }
            }
            value(schedule, state: state, calendar: calendar)
            if schedule.hasDueDate {
                VStack(alignment: .leading, spacing: 3) {
                    let due = schedule.effectiveDueDate(now: now, calendar: calendar)
                    Text(AppFormat.dates.dueText(due, isAllDay: schedule.isAllDay))
                        .font(.body.weight(.medium))
                    if let detail = detail(schedule, calendar: calendar) {
                        Text(detail)
                            .font(.footnote)
                            .opacity(0.86)
                    }
                }
                .foregroundStyle(theme.onMain)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.main, in: RoundedRectangle(cornerRadius: theme.cardRadius + 2, style: .continuous))
    }

    private var subtitle: String {
        [AppText.kindName(item.kind), item.category?.name ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    @ViewBuilder
    private func value(_ schedule: ItemSchedule, state: DueState, calendar: Calendar) -> some View {
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        if schedule.hasDueDate && !schedule.isAllDay && state != .completed && due > now && due.timeIntervalSince(now) < 86_400 {
            Text(timerInterval: now...due, countsDown: true)
                .font(.system(size: 46, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(theme.sand)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        } else {
            let badge = Countdown.badge(for: schedule, now: now, calendar: calendar)
            let isLong = badge.unit.isEmpty
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(isLong ? Countdown.phrase(for: schedule, now: now, calendar: calendar) : badge.value)
                    .font(.system(size: isLong ? 34 : 52, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(state == .overdue || state == .today ? theme.sand : theme.onMain)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                if !badge.unit.isEmpty {
                    Text(state == .overdue ? L("\(badge.unit) überfällig", "\(badge.unit) overdue")
                         : state == .past ? L("\(badge.unit) her", "\(badge.unit) ago") : badge.unit)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(theme.onMain)
                }
            }
            .lineLimit(1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Countdown.phrase(for: schedule, now: now, calendar: calendar))
        }
    }

    private func level(_ schedule: ItemSchedule, state: DueState, calendar: Calendar) -> Double {
        switch state {
        case .overdue, .past: return 0
        default: return 1 - (schedule.progress(now: now, calendar: calendar) ?? 0)
        }
    }

    private func detail(_ schedule: ItemSchedule, calendar: Calendar) -> String? {
        var parts: [String] = []
        if let breakdown = Countdown.breakdown(for: schedule, now: now, calendar: calendar) { parts.append(breakdown) }
        if let count = schedule.yearCount(now: now, calendar: calendar) { parts.append(L("Zum \(count). Mal", "Time no. \(count)")) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

// MARK: - Bausteine

/// Adressen für Karten, Webseiten, Telefon und E-Mail.
enum DetailLinks {
    static func map(_ place: String) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "q", value: place)]
        return components?.url
    }

    static func web(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let full = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard let url = URL(string: full), let scheme = url.scheme?.lowercased(), url.host != nil,
              ["https", "http"].contains(scheme) else { return nil }
        return url
    }

    static func contact(_ text: String) -> URL? {
        if let mail = firstMatch("[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}", in: text) { return URL(string: "mailto:\(mail)") }
        let digits = text.filter { $0.isNumber || $0 == "+" }
        guard digits.count >= 6, !text.contains(where: \.isLetter) || firstMatch("[+0-9][0-9 /()-]{5,}", in: text) != nil else { return nil }
        let number = (firstMatch("[+0-9][0-9 /()-]{5,}", in: text) ?? digits).filter { $0.isNumber || $0 == "+" }
        return URL(string: "tel:\(number)")
    }

    static func contactSymbol(_ text: String) -> String {
        switch contact(text)?.scheme {
        case "mailto": return "envelope"
        case "tel": return "phone"
        default: return "person"
        }
    }

    private static func firstMatch(_ pattern: String, in text: String) -> String? {
        text.range(of: pattern, options: [.regularExpression, .caseInsensitive]).map { String(text[$0]) }
    }
}

private struct InfoLink: View {
    @Environment(\.theme) private var theme
    @Environment(\.openURL) private var openURL
    let symbol: String
    let text: String
    let url: URL?
    let hint: String

    var body: some View {
        if let url {
            Button {
                openURL(url)
            } label: {
                row
            }
            .accessibilityHint(hint)
            .contextMenu {
                Button {
                    UIPasteboard.general.string = text
                } label: {
                    Label(L("Kopieren", "Copy"), systemImage: "doc.on.doc")
                }
            }
        } else {
            row
        }
    }

    private var row: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(theme.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(text)
                .foregroundStyle(url == nil ? theme.ink : theme.accent)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
    }
}

extension AppText {
    /// „heute“, „morgen“, „in 3 Tagen“, „vor 2 Tagen“
    static func relativeDays(_ days: Int) -> String {
        switch days {
        case 0: return L("heute", "today")
        case 1: return L("morgen", "tomorrow")
        case -1: return L("gestern", "yesterday")
        case let value where value > 1: return L("in \(value) Tagen", "in \(value) days")
        default: return L("vor \(-days) Tagen", "\(-days) days ago")
        }
    }
}

/// Zeile im Verlauf.
struct HistoryRow: View {
    @Environment(\.theme) private var theme
    let record: CompletionRecord

    var body: some View {
        let delay = AppFormat.calendar.dayDistance(from: record.dueDate, to: record.completedAt)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(AppFormat.dates.medium(record.completedAt))
                    .font(.subheadline)
                if let note = record.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }
            }
            Spacer()
            status(delay)
                .font(.caption.weight(.medium))
        }
    }

    @ViewBuilder
    private func status(_ delay: Int) -> some View {
        if record.wasSkipped {
            Text(L("Übersprungen", "Skipped")).foregroundStyle(theme.ink2)
        } else if !record.hadDueDate {
            Text(L("Erledigt", "Done")).foregroundStyle(theme.good)
        } else if delay <= 0 {
            Text(delay < 0 ? L("Früher", "Early") : L("Pünktlich", "On time")).foregroundStyle(theme.good)
        } else {
            Text(delay == 1 ? L("1 Tag zu spät", "1 day late") : L("\(delay) Tage zu spät", "\(delay) days late")).foregroundStyle(theme.over)
        }
    }
}

/// Datumsauswahl in einem kleinen Blatt.
struct DateChoiceSheet: View {
    let title: String
    let confirmTitle: String
    let partialFrom: PartialRangeFrom<Date>?
    let partialThrough: PartialRangeThrough<Date>?
    let includesTime: Bool
    let onConfirm: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var date: Date

    init(title: String, confirmTitle: String, initialDate: Date, range: PartialRangeThrough<Date>, includesTime: Bool, onConfirm: @escaping (Date) -> Void) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.partialFrom = nil
        self.partialThrough = range
        self.includesTime = includesTime
        self.onConfirm = onConfirm
        _date = State(initialValue: initialDate)
    }

    init(title: String, confirmTitle: String, initialDate: Date, range: PartialRangeFrom<Date>, includesTime: Bool, onConfirm: @escaping (Date) -> Void) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.partialFrom = range
        self.partialThrough = nil
        self.includesTime = includesTime
        self.onConfirm = onConfirm
        _date = State(initialValue: initialDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                picker
                    .datePickerStyle(.graphical)
                    .themedRows()
            }
            .themedList()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        onConfirm(date)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var picker: some View {
        let components: DatePickerComponents = includesTime ? [.date, .hourAndMinute] : [.date]
        if let partialThrough {
            DatePicker(title, selection: $date, in: partialThrough, displayedComponents: components)
        } else if let partialFrom {
            DatePicker(title, selection: $date, in: partialFrom, displayedComponents: components)
        } else {
            DatePicker(title, selection: $date, displayedComponents: components)
        }
    }
}

/// Systemdialog „Neues Ereignis“, vorausgefüllt (benötigt keine Kalenderberechtigung).
struct AddToCalendarSheet: UIViewControllerRepresentable {
    let item: CountdownItem
    let onFinish: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        let start = item.effectiveDueDate()
        event.title = item.title
        event.isAllDay = item.isAllDay
        event.startDate = start
        event.endDate = item.isAllDay
            ? start.addingTimeInterval(TimeInterval(max(0, item.durationMinutes / 1440 - 1) * 86_400))
            : start.addingTimeInterval(TimeInterval((item.durationMinutes == 0 ? 60 : item.durationMinutes) * 60))
        event.notes = item.notes.isEmpty ? nil : item.notes
        event.location = item.location.isEmpty ? nil : item.location
        event.url = DetailLinks.web(item.link)
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onFinish: () -> Void

        init(onFinish: @escaping () -> Void) {
            self.onFinish = onFinish
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            let finish = onFinish
            MainActor.assumeIsolated {
                finish()
            }
        }
    }
}
