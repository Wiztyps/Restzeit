import RestzeitCore
import SwiftData
import SwiftUI

/// Schnelleingabe: Text tippen oder einsprechen, Datum, Ort und Liste werden erkannt.
///
/// Nach dem Hinzufügen schließt sich das Feld. Wer mehrere Einträge hintereinander tippt oder einspricht, lässt es
/// offen (Einstellungen → Darstellung), dann schließt es Wegwischen.
struct QuickEntrySheet: View {
    let request: QuickEntryRequest

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @AppStorage(SettingsKey.quickEntryStaysOpen, store: AppGroup.defaults) private var staysOpen = false

    @State private var text = ""
    @State private var dictation = DictationService()
    /// Eingesprochen und nicht mehr von Hand geändert.
    @State private var wasSpoken = false
    /// Von Hand gewählt; hat Vorrang vor dem Erkannten.
    @State private var chosenDate: DateChoice?
    @State private var chosenCategoryID: UUID?
    @State private var added: [String] = []
    @State private var showDatePicker = false
    @State private var pickedDate = Date.now
    @FocusState private var isFocused: Bool

    private enum DateChoice: Equatable {
        case none
        case day(Date)
    }

    private var parsed: ParsedEntry {
        var entry = SmartParser.quick(text, now: .now, calendar: AppFormat.calendar, lists: categories.map(\.name))
        switch chosenDate {
        case .some(.none):
            entry.date = nil
            entry.rule = .once
        case .some(.day(let date)):
            let calendar = AppFormat.calendar
            if let recognized = entry.date, !entry.isAllDay {
                // Uhrzeit aus dem Text behalten, nur den Tag wechseln.
                entry.date = calendar.combine(day: date, time: recognized)
            } else {
                entry.date = calendar.noon(of: date)
                entry.isAllDay = true
            }
        case nil:
            break
        }
        return entry
    }

    private var category: ItemCategory? {
        if let chosenCategoryID { return categories.first { $0.id == chosenCategoryID } }
        return CategoryMatcher.match(parsed.listName, in: categories) ?? categories.first { $0.id == request.categoryID }
    }

    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            field
            recognized
            if case .unavailable(let message) = dictation.phase {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            }
            Spacer(minLength: 0)
            actions
        }
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(theme.page.ignoresSafeArea())
        .presentationDetents([.height(310), .medium])
        .presentationDragIndicator(.visible)
        .onAppear {
            #if DEBUG
            if let example = ScreenshotMode.quickEntryText { text = example }
            #endif
            if request.startsDictation {
                Task { await dictation.start() }
            } else {
                isFocused = true
            }
        }
        .onDisappear { dictation.stop() }
        .onChange(of: dictation.transcript) { _, transcript in
            if !transcript.isEmpty {
                text = transcript
                wasSpoken = true
            }
        }
        .onChange(of: isFocused) { if isFocused { wasSpoken = false } }
        .sheet(isPresented: $showDatePicker) { datePicker }
    }

    // MARK: Aufbau

    private var header: some View {
        HStack {
            Text(L("Neuer Eintrag", "New entry"))
                .font(.headline)
                .foregroundStyle(theme.ink)
            Spacer()
            if let last = added.last {
                Label(
                    added.count == 1 ? L("„\(last)“ hinzugefügt", "“\(last)” added") : L("\(added.count) hinzugefügt", "\(added.count) added"),
                    systemImage: "checkmark.circle.fill"
                )
                .font(.footnote.weight(.medium))
                .foregroundStyle(theme.good)
                .lineLimit(1)
                .transition(.opacity)
            }
        }
    }

    private var field: some View {
        HStack(spacing: 4) {
            TextField(L("z. B. Zahnarzt am 5. Januar 10 Uhr", "e.g. dentist on January 5 at 10 am"), text: $text)
                .font(.title3)
                .foregroundStyle(theme.ink)
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit(add)
                .padding(.leading, 14)
                .frame(minHeight: 52)
            Button {
                isFocused = false
                Task { await dictation.toggle() }
            } label: {
                Image(systemName: dictation.isListening ? "waveform" : "mic")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(dictation.isListening ? theme.onAccent : theme.accent)
                    .symbolEffect(.pulse, isActive: dictation.isListening)
                    .frame(width: 44, height: 44)
                    .background(dictation.isListening ? theme.accent : Color.clear,
                                in: RoundedRectangle(cornerRadius: theme.controlRadius, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)
            .accessibilityLabel(dictation.isListening ? L("Einsprechen beenden", "Stop dictation") : L("Einsprechen", "Dictate"))
        }
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
                .strokeBorder(dictation.isListening ? theme.accent : theme.line, lineWidth: dictation.isListening ? 2 : 1)
        }
    }

    /// Was die App verstanden hat. Datum und Liste lassen sich antippen und ändern.
    private var recognized: some View {
        let entry = parsed
        return FlowLayout(spacing: 8) {
            dateMenu(entry)
            categoryMenu
            if entry.rule.isRepeating {
                DetailChip(text: AppText.ruleDescription(entry.rule), systemImage: "repeat")
            }
            if entry.durationMinutes > 0 {
                DetailChip(text: AppText.length(minutes: entry.durationMinutes), systemImage: "clock")
            }
            if !entry.location.isEmpty {
                DetailChip(text: entry.location, systemImage: "mappin.and.ellipse")
            }
            if entry.priority != .none {
                DetailChip(text: AppText.priorityName(entry.priority), systemImage: "flag", tint: theme.over)
            }
            if !entry.contact.isEmpty {
                DetailChip(text: entry.contact, systemImage: "person")
            }
            if !entry.link.isEmpty {
                DetailChip(text: L("Link", "Link"), systemImage: "link")
            }
        }
    }

    private func dateMenu(_ entry: ParsedEntry) -> some View {
        Menu {
            ForEach(dateOptions, id: \.title) { option in
                Button(option.title) { chosenDate = option.choice }
            }
            Divider()
            Button(L("Datum wählen …", "Choose a date …")) {
                pickedDate = entry.date ?? .now
                showDatePicker = true
            }
        } label: {
            DetailChip(
                text: entry.date.map { AppFormat.listDate($0, isAllDay: entry.isAllDay) } ?? AppText.noDate,
                systemImage: "calendar",
                tint: entry.date == nil ? theme.ink2 : theme.accent
            )
        }
    }

    private var dateOptions: [(title: String, choice: DateChoice)] {
        let calendar = AppFormat.calendar
        func day(_ offset: Int) -> DateChoice { .day(calendar.date(byAdding: .day, value: offset, to: .now) ?? .now) }
        return [
            (L("Heute", "Today"), day(0)),
            (L("Morgen", "Tomorrow"), day(1)),
            (L("In einer Woche", "In a week"), day(7)),
            (AppText.noDate, .none)
        ]
    }

    private var categoryMenu: some View {
        Menu {
            ForEach(categories) { category in
                Button {
                    chosenCategoryID = category.id
                } label: {
                    Label(category.name, systemImage: category.symbolName)
                }
            }
        } label: {
            DetailChip(
                text: category?.name ?? L("Ohne Liste", "No list"),
                systemImage: category?.symbolName ?? "folder",
                tint: category.map { Color.list($0.colorHex) } ?? theme.ink2
            )
        }
        .disabled(categories.isEmpty)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                let entry = parsed
                let categoryID = category?.id
                dismiss()
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    router.newItem = NewItemRequest(parsed: entry, categoryID: categoryID)
                }
            } label: {
                Text(L("Mehr Angaben", "More details"))
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(theme.soft, in: RoundedRectangle(cornerRadius: theme.controlRadius + 2, style: .continuous))
            }
            .buttonStyle(.plain)
            Button(L("Hinzufügen", "Add"), action: add)
                .buttonStyle(MainButtonStyle())
                .disabled(isEmpty)
        }
    }

    private var datePicker: some View {
        NavigationStack {
            DatePicker(L("Datum", "Date"), selection: $pickedDate, displayedComponents: [.date])
                .datePickerStyle(.graphical)
                .padding(.horizontal)
                .navigationTitle(L("Datum wählen", "Choose a date"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L("Übernehmen", "Apply")) {
                            chosenDate = .day(pickedDate)
                            showDatePicker = false
                        }
                    }
                }
        }
        .presentationDetents([.medium])
    }

    // MARK: Hinzufügen

    private func add() {
        guard !isEmpty else {
            dismiss()
            return
        }
        dictation.stop()
        let item = ItemActions.create(
            from: parsed, category: category, space: AppSettings.workspace == .work ? Workspace.work.rawValue : "", in: context
        )
        guard staysOpen else {
            ItemFeedback.added(item, context: context, toasts: toasts)
            dismiss()
            return
        }
        withAnimation { added.append(item.title) }
        text = ""
        chosenDate = nil
        // Nach dem Einsprechen soll nicht die Tastatur aufspringen, das Mikrofon ist gleich daneben.
        if !wasSpoken { isFocused = true }
        wasSpoken = false
    }
}
