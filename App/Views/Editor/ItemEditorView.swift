import RestzeitCore
import SwiftData
import SwiftUI

/// Bearbeitbare Kopie eines Eintrags (wird erst beim Speichern übernommen).
struct ItemDraft {
    var title: String = ""
    var kind: ItemKind = .task
    var date: Date
    var isAllDay: Bool = true
    var mode: RepeatMode = .once
    var interval: Int = 1
    var unit: IntervalUnit = .month
    var categoryID: UUID?
    var symbolName: String = "checklist"
    var symbolWasChosen = false
    var colorHex: String?
    var reminderOffsets: [Int]
    var remindersWereChosen = false
    var notes: String = ""
    var isPinned = false

    var rule: RepeatRule {
        mode == .once ? .once : RepeatRule(mode: mode, interval: max(1, interval), unit: unit)
    }

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func new(date: Date?, kind: ItemKind) -> ItemDraft {
        let calendar = AppFormat.calendar
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        let initial = calendar.noon(of: date ?? tomorrow)
        return ItemDraft(
            kind: kind,
            date: initial,
            symbolName: kind == .task ? "checklist" : "calendar",
            reminderOffsets: AppSettings.defaultOffsets(isAllDay: true)
        )
    }

    init(
        title: String = "",
        kind: ItemKind = .task,
        date: Date,
        isAllDay: Bool = true,
        mode: RepeatMode = .once,
        interval: Int = 1,
        unit: IntervalUnit = .month,
        categoryID: UUID? = nil,
        symbolName: String = "checklist",
        colorHex: String? = nil,
        reminderOffsets: [Int] = [],
        notes: String = "",
        isPinned: Bool = false
    ) {
        self.title = title
        self.kind = kind
        self.date = date
        self.isAllDay = isAllDay
        self.mode = mode
        self.interval = interval
        self.unit = unit
        self.categoryID = categoryID
        self.symbolName = symbolName
        self.colorHex = colorHex
        self.reminderOffsets = reminderOffsets
        self.notes = notes
        self.isPinned = isPinned
    }

    init(item: CountdownItem) {
        self.init(
            title: item.title,
            kind: item.kind,
            date: item.dueDate,
            isAllDay: item.isAllDay,
            mode: item.rule.mode,
            interval: item.rule.interval,
            unit: item.rule.unit,
            categoryID: item.category?.id,
            symbolName: item.symbolName,
            colorHex: item.colorHex,
            reminderOffsets: item.reminderOffsets,
            notes: item.notes,
            isPinned: item.isPinned
        )
        symbolWasChosen = true
        remindersWereChosen = true
    }
}

struct ItemEditorView: View {
    let item: CountdownItem?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @State private var draft: ItemDraft
    @State private var showDeleteConfirmation = false
    @State private var showNewCategory = false
    @FocusState private var titleFocused: Bool

    init(item: CountdownItem?, initialDate: Date? = nil, initialKind: ItemKind = .task) {
        self.item = item
        if let item {
            _draft = State(initialValue: ItemDraft(item: item))
        } else {
            _draft = State(initialValue: ItemDraft.new(date: initialDate, kind: initialKind))
        }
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
                titleSection
                dateSection
                repeatSection
                appearanceSection
                reminderSection
                Section("Notizen") {
                    TextField("Notizen, Links, Details …", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...10)
                }
                if item != nil {
                    Section {
                        Button("Eintrag löschen", role: .destructive) {
                            showDeleteConfirmation = true
                        }
                    }
                }
            }
            .navigationTitle(item == nil ? "Neuer Eintrag" : "Bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(item == nil ? "Hinzufügen" : "Fertig") { save() }
                        .disabled(!draft.isValid)
                }
            }
            .onChange(of: draft.kind) { _, newKind in
                if newKind == .event && draft.mode == .afterCompletion {
                    draft.mode = .fixed
                }
                if !draft.symbolWasChosen {
                    draft.symbolName = SymbolGuesser.symbol(for: draft.title, kind: newKind)
                }
            }
            .onChange(of: draft.title) { _, newTitle in
                if !draft.symbolWasChosen {
                    draft.symbolName = SymbolGuesser.symbol(for: newTitle, kind: draft.kind)
                }
            }
            .onChange(of: draft.isAllDay) { _, allDay in
                if !draft.remindersWereChosen {
                    draft.reminderOffsets = AppSettings.defaultOffsets(isAllDay: allDay)
                }
                if !allDay {
                    let hour = calendar.component(.hour, from: draft.date)
                    if hour == 12 { draft.date = calendar.date(on: draft.date, hour: 9, minute: 0) }
                }
            }
            .onAppear {
                if item == nil { titleFocused = true }
            }
            .sheet(isPresented: $showNewCategory) {
                CategoryEditorView(category: nil) { created in
                    draft.categoryID = created.id
                }
            }
            .confirmationDialog("Eintrag löschen?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) {
                    if let item {
                        let context = self.context
                        let toasts = self.toasts
                        dismiss()
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(350))
                            ItemFeedback.delete(item, context: context, toasts: toasts)
                        }
                    }
                }
            }
        }
    }

    // MARK: Abschnitte

    private var titleSection: some View {
        Section {
            HStack(spacing: 12) {
                ItemIcon(symbol: draft.symbolName, colorHex: effectiveColorHex, size: 36)
                TextField("Titel", text: $draft.title)
                    .font(.title3.weight(.semibold))
                    .focused($titleFocused)
                    .submitLabel(.done)
            }
            Picker("Art", selection: $draft.kind) {
                Text("Aufgabe").tag(ItemKind.task)
                Text("Ereignis").tag(ItemKind.event)
            }
            .pickerStyle(.segmented)
        } footer: {
            Text(draft.kind == .task
                 ? "Aufgaben hakst du ab. Was nicht rechtzeitig erledigt ist, bleibt offen, bis du es erledigst."
                 : "Ereignisse zählen bis zum Termin herunter – danach zeigt Restzeit, wie lange es her ist.")
        }
    }

    private var dateSection: some View {
        Section {
            Toggle("Ganztägig", isOn: $draft.isAllDay)
            DatePicker(
                dateLabel,
                selection: $draft.date,
                displayedComponents: draft.isAllDay ? [.date] : [.date, .hourAndMinute]
            )
        } header: {
            Text("Termin")
        } footer: {
            if draft.kind == .event && draft.mode == .fixed {
                Text("Bei Geburtstagen und Jahrestagen das ursprüngliche Datum eingeben – Restzeit berechnet den nächsten Termin und zählt die Jahre.")
            } else if draft.kind == .task && draft.date < calendar.startOfDay(for: .now) {
                Text("Das Datum liegt in der Vergangenheit – die Aufgabe ist damit sofort überfällig.")
            }
        }
    }

    private var dateLabel: String {
        if draft.kind == .event && draft.mode == .fixed { return "Datum (erstes Mal)" }
        if draft.kind == .task { return draft.mode == .once ? "Fällig am" : "Nächster Termin" }
        return "Datum"
    }

    private var repeatSection: some View {
        Section {
            Picker("Wiederholung", selection: $draft.mode) {
                Text("Einmalig").tag(RepeatMode.once)
                Text("Fester Rhythmus").tag(RepeatMode.fixed)
                if draft.kind == .task {
                    Text("Ab Erledigung").tag(RepeatMode.afterCompletion)
                }
            }
            if draft.mode != .once {
                Stepper(value: $draft.interval, in: 1...999) {
                    LabeledContent("Intervall", value: GermanText.ruleDescription(draft.rule))
                }
                Picker("Einheit", selection: $draft.unit) {
                    ForEach(IntervalUnit.allCases) { unit in
                        Text(GermanText.unit(unit, count: draft.interval)).tag(unit)
                    }
                }
                Menu {
                    presetButton("Täglich", 1, .day)
                    presetButton("Wöchentlich", 1, .week)
                    presetButton("Alle 2 Wochen", 2, .week)
                    presetButton("Monatlich", 1, .month)
                    presetButton("Vierteljährlich", 3, .month)
                    presetButton("Halbjährlich", 6, .month)
                    presetButton("Jährlich", 1, .year)
                    presetButton("Alle 2 Jahre", 2, .year)
                } label: {
                    Label("Schnellauswahl", systemImage: "wand.and.stars")
                }
            }
        } header: {
            Text("Wiederholung")
        } footer: {
            Text(repeatFooter)
        }
    }

    private func presetButton(_ title: String, _ interval: Int, _ unit: IntervalUnit) -> some View {
        Button(title) {
            draft.interval = interval
            draft.unit = unit
        }
    }

    private var repeatFooter: String {
        var text = GermanText.modeExplanation(draft.mode, kind: draft.kind)
        let now = Date.now
        let schedule = ItemSchedule(
            kind: draft.kind,
            dueDate: normalizedDate(draft.date),
            isAllDay: draft.isAllDay,
            rule: draft.rule,
            anchorDate: normalizedDate(draft.date)
        )
        switch draft.rule.mode {
        case .afterCompletion:
            if let next = schedule.nextDueIfCompleted(at: now, calendar: calendar) {
                text += "\nBeispiel: heute erledigt → nächster Termin am \(AppFormat.dates.medium(next))."
            }
        case .fixed:
            let dates = schedule.upcomingDates(count: 3, now: now, calendar: calendar)
            if !dates.isEmpty {
                text += "\nNächste Termine: " + dates.map { AppFormat.dates.short($0) }.joined(separator: ", ")
            }
        case .once:
            break
        }
        return text
    }

    private var appearanceSection: some View {
        Section("Kategorie & Aussehen") {
            Picker("Kategorie", selection: $draft.categoryID) {
                Text("Keine").tag(UUID?.none)
                ForEach(categories) { category in
                    Label(category.name, systemImage: category.symbolName)
                        .tag(UUID?.some(category.id))
                }
            }
            Button {
                showNewCategory = true
            } label: {
                Label("Neue Kategorie …", systemImage: "folder.badge.plus")
            }
            NavigationLink {
                SymbolPickerView(selection: symbolBinding, colorHex: effectiveColorHex)
            } label: {
                LabeledContent("Symbol") {
                    Image(systemName: draft.symbolName)
                        .foregroundStyle(Color(hex: effectiveColorHex))
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Farbe")
                ColorPaletteRow(selection: $draft.colorHex, automaticHex: selectedCategory?.colorHex ?? ColorPalette.brandHex)
            }
            Toggle("Anheften", isOn: $draft.isPinned)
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

    private var reminderSection: some View {
        Section {
            NavigationLink {
                ReminderOffsetsView(offsets: reminderBinding, isAllDay: draft.isAllDay)
            } label: {
                LabeledContent("Erinnerungen") {
                    Text(ReminderPresets.summary(for: draft.reminderOffsets, isAllDay: draft.isAllDay))
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                }
            }
        } footer: {
            if draft.kind == .task {
                Text("Überfällige Aufgaben erinnern zusätzlich täglich, bis sie erledigt sind (abschaltbar in den Einstellungen).")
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

    // MARK: Speichern

    private func normalizedDate(_ date: Date) -> Date {
        if draft.isAllDay { return calendar.noon(of: date) }
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return calendar.date(from: components) ?? date
    }

    private func save() {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let date = normalizedDate(draft.date)
        let rule = draft.rule
        let category = selectedCategory

        if let item {
            var schedule = item.schedule
            let dateChanged = abs(schedule.dueDate.timeIntervalSince(date)) >= 60
            let ruleChanged = schedule.rule != rule || schedule.isAllDay != draft.isAllDay
            let kindChanged = schedule.kind != draft.kind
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
            item.schedule = schedule
            item.title = title
            item.notes = draft.notes
            item.symbolName = draft.symbolName
            item.colorHex = draft.colorHex
            item.reminderOffsets = draft.reminderOffsets
            item.isPinned = draft.isPinned
            item.category = category
            item.touch()
            ItemActions.save(context)
            toasts.show("Gespeichert", systemImage: "checkmark.circle.fill")
        } else {
            let schedule = ItemSchedule(
                kind: draft.kind,
                dueDate: date,
                isAllDay: draft.isAllDay,
                rule: rule,
                anchorDate: date
            )
            let newItem = CountdownItem(
                title: title,
                schedule: schedule,
                notes: draft.notes,
                symbolName: draft.symbolName,
                colorHex: draft.colorHex,
                reminderOffsets: draft.reminderOffsets,
                isPinned: draft.isPinned
            )
            context.insert(newItem)
            newItem.category = category
            ItemActions.save(context)
            toasts.show("„\(title)“ hinzugefügt", systemImage: "plus.circle.fill")
        }
        dismiss()
    }
}
