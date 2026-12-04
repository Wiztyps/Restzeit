import EventKit
import EventKitUI
import RestzeitCore
import SwiftData
import SwiftUI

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
                "Eintrag nicht gefunden",
                systemImage: "questionmark.circle",
                description: Text("Der Eintrag wurde gelöscht.")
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
    @Environment(ToastCenter.self) private var toasts
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue

    @State private var sheet: DetailSheet?
    @State private var showDeleteConfirmation = false

    private var calendar: Calendar { AppFormat.calendar }

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let now = timeline.date
            List {
                Section {
                    hero(now: now)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))

                actionSection(now: now)
                detailsSection(now: now)
                upcomingSection(now: now)
                historySection
                if !item.notes.isEmpty {
                    Section("Notizen") {
                        Text(item.notes)
                            .textSelection(.enabled)
                    }
                }
                Section {
                    Button("Eintrag löschen", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Bearbeiten") { sheet = .edit }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        ItemFeedback.togglePin(item, context: context, toasts: toasts)
                    } label: {
                        Label(item.isPinned ? "Nicht mehr anheften" : "Anheften", systemImage: item.isPinned ? "pin.slash" : "pin")
                    }
                    Button {
                        ItemActions.duplicate(item, in: context)
                        toasts.show("Kopie erstellt", systemImage: "plus.square.on.square")
                    } label: {
                        Label("Duplizieren", systemImage: "plus.square.on.square")
                    }
                    Button {
                        sheet = .addToCalendar
                    } label: {
                        Label("In Kalender eintragen", systemImage: "calendar.badge.plus")
                    }
                    ShareLink(item: shareText) {
                        Label("Teilen", systemImage: "square.and.arrow.up")
                    }
                    if item.kind == .event {
                        Button {
                            ItemActions.setArchived(item, !item.isCompleted, in: context)
                        } label: {
                            Label(item.isCompleted ? "Wiederherstellen" : "Archivieren", systemImage: item.isCompleted ? "tray.and.arrow.up" : "archivebox")
                        }
                    }
                } label: {
                    Label("Mehr", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .edit:
                ItemEditorView(item: item)
            case .completeAt:
                DateChoiceSheet(
                    title: "Erledigt am",
                    confirmTitle: "Erledigen",
                    initialDate: .now,
                    range: ...Date.now,
                    includesTime: false
                ) { date in
                    let completion = calendar.isDateInToday(date) ? Date.now : calendar.noon(of: date)
                    ItemFeedback.complete(item, at: completion, context: context, toasts: toasts)
                }
            case .postpone:
                DateChoiceSheet(
                    title: "Verschieben auf",
                    confirmTitle: "Verschieben",
                    initialDate: calendar.date(byAdding: .day, value: 1, to: max(item.dueDate, .now)) ?? .now,
                    range: Date.now...,
                    includesTime: !item.isAllDay
                ) { date in
                    ItemActions.postpone(item, to: date, in: context)
                    toasts.show("Verschoben auf \(AppFormat.listDate(item.dueDate, isAllDay: item.isAllDay))", systemImage: "calendar")
                }
            case .addToCalendar:
                AddToCalendarSheet(
                    title: item.title,
                    start: item.effectiveDueDate(),
                    isAllDay: item.isAllDay,
                    notes: item.notes.isEmpty ? nil : item.notes
                ) {
                    self.sheet = nil
                }
                .ignoresSafeArea()
            }
        }
        .confirmationDialog("„\(item.title)“ löschen?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                deleteAndClose()
            }
        } message: {
            Text("Der Verlauf wird ebenfalls gelöscht.")
        }
    }

    // MARK: Kopfbereich

    @ViewBuilder
    private func hero(now: Date) -> some View {
        let schedule = item.schedule
        let state = schedule.state(now: now, calendar: calendar)
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let tint = state.tint(dayDelta: calendar.dayDistance(from: now, to: due))
        let badge = Countdown.badge(for: schedule, now: now, calendar: calendar)
        let style = CountdownStyle(rawValue: styleRaw) ?? .days

        VStack(spacing: 14) {
            ItemIcon(symbol: item.symbolName, colorHex: item.displayColorHex, size: 64)

            VStack(spacing: 4) {
                Text(item.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Text(GermanText.kindName(item.kind))
                    if let category = item.category {
                        Text("·")
                        Text(category.name)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            HStack(alignment: .center, spacing: 20) {
                VStack(spacing: 0) {
                    Text(badge.value)
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    if !badge.unit.isEmpty {
                        Text(badge.unit)
                            .font(.headline)
                    }
                }
                .foregroundStyle(tint)

                if let progress = schedule.progress(now: now, calendar: calendar), state != .completed {
                    ZStack {
                        ProgressRing(progress: progress, tint: tint, lineWidth: 8)
                        Text("\(Int((progress * 100).rounded())) %")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                    .frame(width: 64, height: 64)
                }
            }

            VStack(spacing: 4) {
                Text(Countdown.phrase(for: schedule, now: now, calendar: calendar, style: style))
                    .font(.headline)
                    .foregroundStyle(tint)
                Text(AppFormat.dates.dueText(due, isAllDay: schedule.isAllDay))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let breakdown = Countdown.breakdown(for: schedule, now: now, calendar: calendar) {
                    Text(breakdown)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let count = schedule.yearCount(now: now, calendar: calendar) {
                    Text("Zum \(count). Mal")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                if !schedule.isAllDay, due > now, due.timeIntervalSince(now) < 24 * 3600, state != .completed {
                    Text(timerInterval: now...due, countsDown: true)
                        .font(.title3.monospacedDigit().weight(.semibold))
                        .foregroundStyle(tint)
                        .padding(.top, 4)
                }
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: Aktionen

    @ViewBuilder
    private func actionSection(now: Date) -> some View {
        let schedule = item.schedule
        if item.kind == .task {
            if item.isCompleted {
                Section {
                    Button {
                        ItemActions.setArchived(item, false, in: context)
                        toasts.show("Wieder geöffnet", systemImage: "arrow.uturn.backward")
                    } label: {
                        Label("Wieder öffnen", systemImage: "arrow.uturn.backward.circle")
                    }
                } footer: {
                    if let completedAt = item.completedAt {
                        Text("Erledigt am \(AppFormat.dates.medium(completedAt)).")
                    }
                }
            } else {
                Section {
                    Button {
                        ItemFeedback.complete(item, context: context, toasts: toasts)
                    } label: {
                        Label("Jetzt erledigt", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                    }
                    Button {
                        sheet = .completeAt
                    } label: {
                        Label("Erledigt am …", systemImage: "calendar.badge.checkmark")
                    }
                    if schedule.rule.isRepeating {
                        Button {
                            ItemFeedback.skip(item, context: context, toasts: toasts)
                        } label: {
                            Label("Termin überspringen", systemImage: "forward")
                        }
                    }
                    Button {
                        sheet = .postpone
                    } label: {
                        Label("Verschieben …", systemImage: "calendar.badge.clock")
                    }
                    let missed = schedule.missedOccurrences(now: now, calendar: calendar)
                    if missed > 0 {
                        Button {
                            ItemActions.catchUp(item, in: context)
                            toasts.show("Auf den nächsten Termin gesprungen", systemImage: "forward.end")
                        } label: {
                            Label(
                                missed == 1 ? "1 verpassten Termin überspringen" : "\(missed) verpasste Termine überspringen",
                                systemImage: "forward.end"
                            )
                        }
                    }
                } footer: {
                    if let next = schedule.nextDueIfCompleted(at: now, calendar: calendar) {
                        Text("Erledigst du jetzt, ist der nächste Termin am \(AppFormat.dates.dueText(next, isAllDay: schedule.isAllDay)).")
                    } else {
                        Text("Einmalige Aufgabe – sie bleibt offen, bis du sie erledigst.")
                    }
                }
            }
        } else if item.isCompleted {
            Section {
                Button {
                    ItemActions.setArchived(item, false, in: context)
                } label: {
                    Label("Aus dem Archiv holen", systemImage: "tray.and.arrow.up")
                }
            }
        }
    }

    // MARK: Details

    private func detailsSection(now: Date) -> some View {
        let schedule = item.schedule
        return Section("Details") {
            LabeledContent("Wiederholung", value: GermanText.ruleDescription(schedule.rule))
            if schedule.rule.isRepeating {
                Text(GermanText.modeExplanation(schedule.rule.mode, kind: schedule.kind))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if schedule.rule.mode == .fixed && item.kind == .event
                && calendar.dayDistance(from: schedule.anchorDate, to: schedule.effectiveDueDate(now: now, calendar: calendar)) > 0 {
                LabeledContent("Erstes Mal", value: AppFormat.dates.medium(schedule.anchorDate))
            }
            if let last = schedule.lastCompletedAt {
                LabeledContent("Zuletzt erledigt", value: AppFormat.dates.medium(last))
            }
            LabeledContent("Erinnerungen", value: ReminderPresets.summary(for: item.reminderOffsets, isAllDay: item.isAllDay))
            if let source = item.sourceName {
                LabeledContent("Herkunft", value: source)
            }
            LabeledContent("Angelegt", value: AppFormat.dates.medium(item.createdAt))
        }
    }

    @ViewBuilder
    private func upcomingSection(now: Date) -> some View {
        let dates = item.schedule.upcomingDates(count: 6, now: now, calendar: calendar)
        if dates.count > 1 {
            Section("Nächste Termine") {
                ForEach(dates, id: \.self) { date in
                    HStack {
                        Text(AppFormat.dates.dueText(date, isAllDay: item.isAllDay))
                        Spacer()
                        Text(relativeDays(to: date, now: now))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    // MARK: Verlauf

    @ViewBuilder
    private var historySection: some View {
        let history = item.history
        if !history.isEmpty {
            let done = history.filter { !$0.wasSkipped }
            let onTime = done.filter { calendar.dayDistance(from: $0.dueDate, to: $0.completedAt) <= 0 }.count
            Section {
                ForEach(history.prefix(30)) { record in
                    HistoryRow(record: record)
                }
                Button {
                    if ItemActions.undoLastCompletion(item, in: context) {
                        toasts.show("Letzter Eintrag im Verlauf rückgängig gemacht", systemImage: "arrow.uturn.backward")
                    }
                } label: {
                    Label("Letzten Eintrag rückgängig machen", systemImage: "arrow.uturn.backward")
                }
            } header: {
                Text("Verlauf")
            } footer: {
                if !done.isEmpty {
                    Text("\(done.count)× erledigt · \(Int((Double(onTime) / Double(done.count) * 100).rounded())) % pünktlich")
                }
            }
        }
    }

    // MARK: Hilfen

    private func relativeDays(to date: Date, now: Date) -> String {
        let days = calendar.dayDistance(from: now, to: date)
        switch days {
        case 0: return "heute"
        case 1: return "morgen"
        case let value where value > 1: return "in \(value) Tagen"
        default: return "vor \(-days) Tagen"
        }
    }

    private var shareText: String {
        let now = Date.now
        let schedule = item.schedule
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let phrase = Countdown.phrase(for: schedule, now: now, calendar: calendar)
        return "\(item.title): \(phrase) (\(AppFormat.dates.dueText(due, isAllDay: schedule.isAllDay)))"
    }

    private func deleteAndClose() {
        let target = item
        let context = self.context
        let toasts = self.toasts
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            ItemFeedback.delete(target, context: context, toasts: toasts)
        }
    }
}

/// Zeile im Verlauf.
struct HistoryRow: View {
    let record: CompletionRecord

    var body: some View {
        let calendar = AppFormat.calendar
        let delay = calendar.dayDistance(from: record.dueDate, to: record.completedAt)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(AppFormat.dates.medium(record.completedAt))
                    .font(.subheadline)
                if let note = record.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if record.wasSkipped {
                Label("Übersprungen", systemImage: "forward")
                    .foregroundStyle(.secondary)
            } else if delay <= 0 {
                Label(delay < 0 ? "Früher" : "Pünktlich", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Label(delay == 1 ? "1 Tag zu spät" : "\(delay) Tage zu spät", systemImage: "clock.badge.exclamationmark")
                    .foregroundStyle(.orange)
            }
        }
        .font(.caption.weight(.medium))
        .labelStyle(.titleAndIcon)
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
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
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
    let title: String
    let start: Date
    let isAllDay: Bool
    let notes: String?
    let onFinish: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = title
        event.isAllDay = isAllDay
        event.startDate = start
        event.endDate = isAllDay ? start : start.addingTimeInterval(3600)
        event.notes = notes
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
