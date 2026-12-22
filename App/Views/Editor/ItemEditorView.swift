import RestzeitCore
import SwiftData
import SwiftUI
import UIKit

/// Bearbeitbare Kopie eines Eintrags (wird erst beim Speichern übernommen).
struct ItemDraft {
    var title = ""
    var kind: ItemKind = .task
    var hasDueDate = true
    var date: Date
    var isAllDay = true
    var durationMinutes = 0
    var mode: RepeatMode = .once
    var interval = 1
    var unit: IntervalUnit = .month
    var categoryID: UUID?
    var space = ""
    var symbolName = "checklist"
    var symbolWasChosen = false
    var colorHex: String?
    var reminderOffsets: [Int] = []
    var remindersWereChosen = false
    var location = ""
    var link = ""
    var contact = ""
    var priority: ItemPriority = .none
    var checklist: [ChecklistDraft] = []
    var notes = ""
    var points = 0
    var isPinned = false

    /// Zeile der Unterliste mit fester Kennung, damit die Tastatur beim Tippen nicht springt.
    struct ChecklistDraft: Identifiable {
        let id = UUID()
        var text: String
        var isDone = false
    }

    var rule: RepeatRule {
        mode == .once || !hasDueDate ? .once : RepeatRule(mode: mode, interval: max(1, interval), unit: unit)
    }

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(request: NewItemRequest) {
        let calendar = AppFormat.calendar
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        date = calendar.noon(of: request.date ?? tomorrow)
        categoryID = request.categoryID
        space = AppSettings.workspace == .work ? Workspace.work.rawValue : ""
        reminderOffsets = AppSettings.defaultOffsets(isAllDay: true)
        guard let parsed = request.parsed else { return }
        title = parsed.title
        kind = parsed.kind
        hasDueDate = parsed.date != nil
        if let due = parsed.date { date = due }
        isAllDay = parsed.isAllDay
        durationMinutes = parsed.durationMinutes
        mode = parsed.rule.mode
        interval = parsed.rule.interval
        unit = parsed.rule.unit
        location = parsed.location
        link = parsed.link
        contact = parsed.contact
        priority = parsed.priority
        notes = parsed.notes
        symbolName = SymbolGuesser.symbol(for: title, kind: kind)
        reminderOffsets = AppSettings.defaultOffsets(isAllDay: isAllDay)
    }

    init(item: CountdownItem) {
        title = item.title
        kind = item.kind
        hasDueDate = item.hasDueDate
        date = item.hasDueDate ? item.dueDate : AppFormat.calendar.noon(of: .now)
        isAllDay = item.isAllDay
        durationMinutes = item.durationMinutes
        mode = item.rule.mode
        interval = item.rule.interval
        unit = item.rule.unit
        categoryID = item.category?.id
        space = item.spaceRaw
        symbolName = item.symbolName
        symbolWasChosen = true
        colorHex = item.colorHex
        reminderOffsets = item.reminderOffsets
        remindersWereChosen = item.hasDueDate
        location = item.location
        link = item.link
        contact = item.contact
        priority = item.priority
        checklist = Checklist.decode(item.checklistRaw).map { ChecklistDraft(text: $0.text, isDone: $0.isDone) }
        notes = item.notes
        points = item.points
        isPinned = item.isPinned
    }

    var details: EntryDetails {
        func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
        return EntryDetails(
            location: trimmed(location), link: trimmed(link), contact: trimmed(contact), priority: priority,
            durationMinutes: hasDueDate ? durationMinutes : 0,
            checklist: Checklist.encode(checklist.map { ChecklistEntry(text: $0.text, isDone: $0.isDone) }),
            space: space, points: points
        )
    }
}

struct ItemEditorView: View {
    let item: CountdownItem?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @State private var draft: ItemDraft
    @State private var showDeleteConfirmation = false
    @State private var showNewCategory = false
    @FocusState private var titleFocused: Bool
    @FocusState private var focusedLine: UUID?

    init(item: CountdownItem) {
        self.item = item
        _draft = State(initialValue: ItemDraft(item: item))
    }

    init(request: NewItemRequest) {
        item = nil
        _draft = State(initialValue: ItemDraft(request: request))
    }

    private var calendar: Calendar { AppFormat.calendar }

    private var selectedCategory: ItemCategory? {
        guard let id = draft.categoryID else { return nil }
        return categories.first { $0.id == id }
    }

    private var effectiveColorHex: String {
        draft.colorHex ?? selectedCategory?.colorHex ?? ColorPalette.brandHex
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    titleSection
                    dateSection
                    if draft.hasDueDate && item?.isComplexSeries != true { repeatSection }
                    listSection
                    placeSection
                    checklistSection
                    notesSection
                    if draft.hasDueDate { reminderSection }
                    appearanceSection
                    if AppSettings.hannahActive { pointsSection }
                    if item != nil {
                        Section {
                            Button(L("Eintrag löschen", "Delete entry"), role: .destructive) {
                                showDeleteConfirmation = true
                            }
                        }
                    }
                }
                .themedRows()
            }
            .themedList()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item == nil ? L("Neuer Eintrag", "New entry") : L("Bearbeiten", "Edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(item == nil ? L("Hinzufügen", "Add") : L("Fertig", "Done")) { save() }
                        .disabled(!draft.isValid)
                }
            }
            .modifier(DraftReactions(draft: $draft))
            .onAppear {
                if item == nil && draft.title.isEmpty { titleFocused = true }
            }
            .sheet(isPresented: $showNewCategory) {
                CategoryEditorView(category: nil) { created in
                    draft.categoryID = created.id
                }
            }
            .confirmationDialog(L("Eintrag löschen?", "Delete entry?"), isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
                Button(L("Löschen", "Delete"), role: .destructive) { deleteAndClose() }
            }
        }
    }

    // MARK: Abschnitte

    private var titleSection: some View {
        Section {
            HStack(spacing: 12) {
                ItemIcon(symbol: draft.symbolName, colorHex: effectiveColorHex, size: 36)
                TextField(L("Titel", "Title"), text: $draft.title)
                    .font(.title3.weight(.semibold))
                    .focused($titleFocused)
                    .submitLabel(.done)
            }
            Picker(L("Art", "Type"), selection: $draft.kind) {
                Text(AppText.kindName(.task)).tag(ItemKind.task)
                Text(AppText.kindName(.event)).tag(ItemKind.event)
            }
            .pickerStyle(.segmented)
        } footer: {
            Text(draft.kind == .task
                 ? L("Aufgaben hakst du ab. Was nicht erledigt ist, bleibt offen.",
                     "You check tasks off. Whatever isn't done stays open.")
                 : L("Ereignisse zählen bis zum Termin herunter. Danach siehst du, wie lange es her ist.",
                     "Events count down to their date. Afterwards you see how long ago it was."))
        }
    }

    private var dateSection: some View {
        Section {
            if item?.isComplexSeries == true {
                LabeledContent(L("Termin", "Date"), value: AppFormat.dates.dueText(draft.date, isAllDay: draft.isAllDay))
                Text(L("Diese Serie folgt einem besonderen Rhythmus. Ihre Termine kommen aus dem Kalender und lassen sich nur dort ändern.",
                       "This series has a special rhythm. Its dates come from the calendar and can only be changed there."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            } else {
                Toggle(L("Mit Termin", "With a date"), isOn: $draft.hasDueDate.animation())
                if draft.hasDueDate {
                    Toggle(L("Ganztägig", "All day"), isOn: $draft.isAllDay)
                    DatePicker(
                        dateLabel,
                        selection: $draft.date,
                        displayedComponents: draft.isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    durationRow
                }
            }
        } header: {
            Text(L("Termin", "Date"))
        } footer: {
            if !draft.hasDueDate {
                Text(L("Der Eintrag steht unter „Ohne Termin“, bis du ihn erledigst oder ihm ein Datum gibst.",
                       "The entry stays under “No date” until you finish it or give it a date."))
            } else if draft.kind == .event && draft.mode == .fixed {
                Text(L("Gib bei Geburtstagen und Jahrestagen das ursprüngliche Datum ein. \(AppInfo.name) berechnet den nächsten Termin und zählt die Jahre.",
                       "For birthdays and anniversaries, enter the original date. \(AppInfo.name) works out the next one and counts the years."))
            } else if draft.kind == .task && draft.date < calendar.startOfDay(for: .now) {
                Text(L("Das Datum liegt in der Vergangenheit, die Aufgabe ist damit sofort überfällig.",
                       "This date is in the past, so the task is overdue right away."))
            }
        }
    }

    private var dateLabel: String {
        if draft.kind == .event && draft.mode == .fixed { return L("Datum (erstes Mal)", "Date (first time)") }
        if draft.kind == .task { return draft.mode == .once ? L("Fällig am", "Due on") : L("Nächster Termin", "Next date") }
        return L("Datum", "Date")
    }

    @ViewBuilder
    private var durationRow: some View {
        if draft.isAllDay {
            Stepper(value: dayCount, in: 1...60) {
                LabeledContent(L("Dauer", "Duration"), value: AppText.days(dayCount.wrappedValue))
            }
        } else {
            Picker(L("Dauer", "Duration"), selection: $draft.durationMinutes) {
                Text(L("Keine Angabe", "Not set")).tag(0)
                ForEach(durationChoices, id: \.self) { Text(AppText.length(minutes: $0)).tag($0) }
            }
        }
    }

    private var durationChoices: [Int] {
        let standard = [15, 30, 45, 60, 90, 120, 180, 240, 480]
        let current = draft.durationMinutes
        return current == 0 || standard.contains(current) ? standard : (standard + [current]).sorted()
    }

    private var dayCount: Binding<Int> {
        Binding(
            get: { max(1, draft.durationMinutes / 1440) },
            set: { draft.durationMinutes = $0 <= 1 ? 0 : $0 * 1440 }
        )
    }

    private var repeatSection: some View {
        Section {
            Picker(L("Wiederholung", "Repeat"), selection: $draft.mode) {
                Text(AppText.modeName(.once)).tag(RepeatMode.once)
                Text(AppText.modeName(.fixed)).tag(RepeatMode.fixed)
                if draft.kind == .task {
                    Text(AppText.modeName(.afterCompletion)).tag(RepeatMode.afterCompletion)
                }
            }
            if draft.mode != .once {
                Stepper(value: $draft.interval, in: 1...999) {
                    LabeledContent(L("Intervall", "Interval"), value: AppText.ruleDescription(draft.rule))
                }
                Picker(L("Einheit", "Unit"), selection: $draft.unit) {
                    ForEach(IntervalUnit.allCases) { unit in
                        Text(AppText.unit(unit, count: draft.interval)).tag(unit)
                    }
                }
                Menu {
                    ForEach(Self.presets, id: \.self) { preset in
                        Button(AppText.ruleDescription(preset)) {
                            draft.interval = preset.interval
                            draft.unit = preset.unit
                        }
                    }
                } label: {
                    Label(L("Schnellauswahl", "Presets"), systemImage: "wand.and.stars")
                }
            }
        } footer: {
            if draft.mode != .once { Text(repeatFooter) }
        }
    }

    private static let presets: [RepeatRule] = [
        RepeatRule(mode: .fixed, interval: 1, unit: .day), RepeatRule(mode: .fixed, interval: 1, unit: .week),
        RepeatRule(mode: .fixed, interval: 2, unit: .week), RepeatRule(mode: .fixed, interval: 1, unit: .month),
        RepeatRule(mode: .fixed, interval: 3, unit: .month), RepeatRule(mode: .fixed, interval: 6, unit: .month),
        RepeatRule(mode: .fixed, interval: 1, unit: .year), RepeatRule(mode: .fixed, interval: 2, unit: .year)
    ]

    private var repeatFooter: String {
        var text = AppText.modeExplanation(draft.mode, kind: draft.kind)
        let now = Date.now
        let date = normalizedDate(draft.date)
        let schedule = ItemSchedule(kind: draft.kind, dueDate: date, isAllDay: draft.isAllDay, rule: draft.rule, anchorDate: date)
        switch draft.rule.mode {
        case .afterCompletion:
            if let next = schedule.nextDueIfCompleted(at: now, calendar: calendar) {
                let nextText = AppFormat.dates.medium(next)
                text += L("\nBeispiel: heute erledigt, nächster Termin am \(nextText).", "\nExample: done today, next date \(nextText).")
            }
        case .fixed:
            let dates = schedule.upcomingDates(count: 3, now: now, calendar: calendar)
            if !dates.isEmpty {
                let list = AppText.joinList(dates.map { AppFormat.dates.short($0) })
                text += L("\nNächste Termine: \(list)", "\nNext dates: \(list)")
            }
        case .once:
            break
        }
        return text
    }

    private var listSection: some View {
        Section {
            Picker(L("Liste", "List"), selection: $draft.categoryID) {
                Text(L("Keine", "None")).tag(UUID?.none)
                ForEach(categories) { category in
                    Label(category.name, systemImage: category.symbolName)
                        .tag(UUID?.some(category.id))
                }
            }
            Button {
                showNewCategory = true
            } label: {
                Label(L("Neue Liste", "New list"), systemImage: "folder.badge.plus")
            }
            if AppSettings.workspacesEnabled && draft.categoryID == nil {
                Picker(L("Bereich", "Space"), selection: $draft.space) {
                    Text(Workspace.personal.title).tag("")
                    Text(Workspace.work.title).tag(Workspace.work.rawValue)
                }
            }
            Picker(L("Priorität", "Priority"), selection: $draft.priority) {
                ForEach(ItemPriority.allCases) { Text(AppText.priorityName($0)).tag($0) }
            }
            Toggle(L("Anheften", "Pin"), isOn: $draft.isPinned)
        }
    }

    private var placeSection: some View {
        Section(L("Angaben", "Details")) {
            fieldRow("mappin.and.ellipse", L("Ort", "Location"), text: $draft.location, content: .fullStreetAddress)
            fieldRow("link", L("Link", "Link"), text: $draft.link, keyboard: .URL, content: .URL)
            fieldRow("person", L("Person, Telefon oder E-Mail", "Person, phone or email"), text: $draft.contact)
        }
    }

    private func fieldRow(
        _ symbol: String, _ placeholder: String, text: Binding<String>,
        keyboard: UIKeyboardType = .default, content: UITextContentType? = nil
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(theme.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textContentType(content)
                .textInputAutocapitalization(keyboard == .URL ? .never : .sentences)
                .autocorrectionDisabled(keyboard == .URL)
        }
    }

    private var checklistSection: some View {
        Section(L("Unterliste", "Checklist")) {
            ForEach($draft.checklist) { $entry in
                HStack(spacing: 12) {
                    Button {
                        entry.isDone.toggle()
                    } label: {
                        Image(systemName: entry.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(entry.isDone ? theme.good : theme.ink2)
                            .frame(width: 24)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(entry.isDone ? L("Erledigt", "Done") : L("Offen", "Open"))
                    TextField(L("Punkt", "Item"), text: $entry.text)
                        .focused($focusedLine, equals: entry.id)
                        .submitLabel(.next)
                        .onSubmit(addLine)
                }
            }
            .onDelete { draft.checklist.remove(atOffsets: $0) }
            .onMove { draft.checklist.move(fromOffsets: $0, toOffset: $1) }
            Button(action: addLine) {
                Label(L("Punkt hinzufügen", "Add item"), systemImage: "plus")
            }
        }
    }

    private func addLine() {
        if let last = draft.checklist.last, last.text.trimmingCharacters(in: .whitespaces).isEmpty {
            focusedLine = nil
            return
        }
        let line = ItemDraft.ChecklistDraft(text: "")
        draft.checklist.append(line)
        focusedLine = line.id
    }

    private var notesSection: some View {
        Section(L("Notizen", "Notes")) {
            TextField(L("Was sonst noch wichtig ist", "Anything else worth noting"), text: $draft.notes, axis: .vertical)
                .lineLimit(3...12)
        }
    }

    private var reminderSection: some View {
        Section {
            NavigationLink {
                ReminderOffsetsView(offsets: reminderBinding, isAllDay: draft.isAllDay)
            } label: {
                LabeledContent(L("Mitteilungen", "Notifications")) {
                    Text(ReminderPresets.summary(for: draft.reminderOffsets, isAllDay: draft.isAllDay))
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                }
            }
        } footer: {
            if draft.kind == .task {
                Text(L("Überfällige Aufgaben melden sich zusätzlich täglich, bis sie erledigt sind. Das lässt sich in den Einstellungen abschalten.",
                       "Overdue tasks also notify you daily until they are done. You can turn this off in Settings."))
            }
        }
    }

    private var reminderBinding: Binding<[Int]> {
        Binding(
            get: { draft.reminderOffsets },
            set: { newValue in
                draft.reminderOffsets = newValue
                draft.remindersWereChosen = true
            }
        )
    }

    private var appearanceSection: some View {
        Section(L("Aussehen", "Appearance")) {
            NavigationLink {
                SymbolPickerView(selection: symbolBinding, colorHex: effectiveColorHex)
            } label: {
                LabeledContent(L("Symbol", "Symbol")) {
                    Image(systemName: draft.symbolName)
                        .foregroundStyle(Color.list(effectiveColorHex))
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Farbe", "Color"))
                ColorPaletteRow(selection: $draft.colorHex, automaticHex: selectedCategory?.colorHex ?? ColorPalette.brandHex)
            }
        }
    }

    private var symbolBinding: Binding<String> {
        Binding(
            get: { draft.symbolName },
            set: { newValue in
                draft.symbolName = newValue
                draft.symbolWasChosen = true
            }
        )
    }

    private var pointsSection: some View {
        Section {
            Stepper(value: $draft.points, in: 0...500, step: 5) {
                LabeledContent(
                    L("Punkte", "Points"),
                    value: draft.points == 0 ? L("Standard (\(AppSettings.rewardRules.basePoints))", "Default (\(AppSettings.rewardRules.basePoints))") : "\(draft.points)"
                )
            }
        }
    }

    // MARK: Speichern

    private func normalizedDate(_ date: Date) -> Date {
        if draft.isAllDay { return calendar.noon(of: date) }
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return calendar.date(from: components) ?? date
    }

    private func save() {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        if let item {
            update(item, title: title)
            toasts.show(L("Gespeichert", "Saved"))
        } else {
            insert(title: title)
        }
        dismiss()
    }

    private func update(_ item: CountdownItem, title: String) {
        if !item.isComplexSeries { item.schedule = updatedSchedule(of: item) }
        item.title = title
        item.notes = draft.notes
        item.symbolName = draft.symbolName
        item.colorHex = draft.colorHex
        item.reminderOffsets = draft.hasDueDate ? draft.reminderOffsets : []
        item.isPinned = draft.isPinned
        item.details = draft.details
        item.category = selectedCategory
        item.touch()
        ItemActions.save(context)
    }

    private func updatedSchedule(of item: CountdownItem) -> ItemSchedule {
        var schedule = item.schedule
        guard draft.hasDueDate else {
            return ItemSchedule(
                kind: draft.kind, dueDate: schedule.dueDate, isCompleted: schedule.isCompleted, completedAt: schedule.completedAt,
                lastCompletedAt: schedule.lastCompletedAt, createdAt: schedule.createdAt, hasDueDate: false
            )
        }
        let date = normalizedDate(draft.date)
        let rule = draft.rule
        let dateChanged = !schedule.hasDueDate || abs(schedule.dueDate.timeIntervalSince(date)) >= 60
        let ruleChanged = schedule.rule != rule || schedule.isAllDay != draft.isAllDay
        let kindChanged = schedule.kind != draft.kind
        schedule.hasDueDate = true
        schedule.kind = draft.kind
        schedule.isAllDay = draft.isAllDay
        schedule.rule = rule
        if dateChanged || ruleChanged || kindChanged {
            schedule.dueDate = date
            schedule.anchorDate = date
            // Wird ein Jahrestag zur Aufgabe, beginnt sie beim nächsten Termin statt beim Ursprungsdatum.
            if kindChanged && draft.kind == .task && rule.mode == .fixed && !dateChanged {
                let reference = draft.isAllDay ? calendar.startOfDay(for: .now) : Date.now
                schedule.dueDate = Recurrence.firstOccurrence(onOrAfter: reference, anchor: date, rule: rule, calendar: calendar)
            }
        }
        return schedule
    }

    private func insert(title: String) {
        let date = normalizedDate(draft.date)
        let schedule = draft.hasDueDate
            ? ItemSchedule(kind: draft.kind, dueDate: date, isAllDay: draft.isAllDay, rule: draft.rule, anchorDate: date)
            : .unscheduled(kind: draft.kind)
        let newItem = CountdownItem(
            title: title,
            schedule: schedule,
            notes: draft.notes,
            symbolName: draft.symbolName,
            colorHex: draft.colorHex,
            reminderOffsets: draft.hasDueDate ? draft.reminderOffsets : [],
            isPinned: draft.isPinned
        )
        newItem.details = draft.details
        context.insert(newItem)
        newItem.category = selectedCategory
        FreshItems.shared.add(newItem.id)
        ItemActions.save(context)
        toasts.show(L("„\(title)“ hinzugefügt", "“\(title)” added"), systemImage: "plus.circle.fill")
    }

    private func deleteAndClose() {
        guard let item else { return }
        let context = self.context
        let toasts = self.toasts
        dismiss()
        Task { @MainActor in
            // Erst das Blatt schließen, dann löschen – sonst zeigt es kurz einen gelöschten Eintrag.
            try? await Task.sleep(for: .milliseconds(400))
            ItemFeedback.delete(item, context: context, toasts: toasts)
        }
    }
}

/// Vorschläge, die sich aus anderen Angaben ergeben (Symbol, Mitteilungen, Uhrzeit).
private struct DraftReactions: ViewModifier {
    @Binding var draft: ItemDraft

    func body(content: Content) -> some View {
        content
            .onChange(of: draft.kind) { _, kind in
                if kind == .event && draft.mode == .afterCompletion { draft.mode = .fixed }
                guessSymbol()
            }
            .onChange(of: draft.title) { guessSymbol() }
            .onChange(of: draft.hasDueDate) { _, hasDate in
                if hasDate && !draft.remindersWereChosen {
                    draft.reminderOffsets = AppSettings.defaultOffsets(isAllDay: draft.isAllDay)
                }
            }
            .onChange(of: draft.isAllDay) { _, allDay in
                if !draft.remindersWereChosen {
                    draft.reminderOffsets = AppSettings.defaultOffsets(isAllDay: allDay)
                }
                draft.durationMinutes = 0
                let calendar = AppFormat.calendar
                if !allDay && calendar.component(.hour, from: draft.date) == 12 {
                    draft.date = calendar.date(on: draft.date, hour: 9, minute: 0)
                }
            }
    }

    private func guessSymbol() {
        if !draft.symbolWasChosen {
            draft.symbolName = SymbolGuesser.symbol(for: draft.title, kind: draft.kind)
        }
    }
}
