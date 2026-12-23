import RestzeitCore
import SwiftData
import SwiftUI

/// Alle Listen an einem Ort: Der Schalter blendet eine Liste aus, ein Tipp auf den Namen bearbeitet sie.
/// Verbundene Kalender und Erinnerungslisten sind in der App auch Listen.
///
/// Die Auswahl gilt für die ganze App und bleibt gespeichert. Ausgeblendetes verschwindet nur aus dem Blick:
/// Es wird weiter abgeglichen, erinnert wie bisher und lässt sich suchen.
struct ListSettingsView: View {
    /// Als Blatt über das Filter-Symbol geöffnet: „Fertig“ statt „Neue Liste“.
    var onDone: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    @Environment(CalendarImportService.self) private var access
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @Query private var items: [CountdownItem]
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.hiddenCalendars, store: AppGroup.defaults) private var hiddenCalendarsRaw = ""
    @AppStorage(SettingsKey.eventsInOverview, store: AppGroup.defaults) private var eventsInOverview = true
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.countsWorkdays, store: AppGroup.defaults) private var countsWorkdays = false
    @AppStorage(SettingsKey.holidayRegion, store: AppGroup.defaults) private var holidayRegion = ""
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    @State private var editingCategory: ItemCategory?
    @State private var showNewList = false

    var body: some View {
        let groups = groups(activeCounts)
        return Form {
            Group {
                Section {
                    Toggle(isOn: $eventsInOverview) {
                        SettingsText(L("Ereignisse in der Übersicht", "Events in the overview"),
                                     detail: L("Aus heißt: Sie stehen nur im Kalender", "Off means: they are only in the calendar"))
                    }
                }
                if groups.isEmpty {
                    EmptyHint(
                        title: L("Keine Listen", "No lists"), systemImage: "folder",
                        message: L("Listen ordnen deine Einträge und geben ihnen eine Farbe.", "Lists organize your entries and give them a color.")
                    )
                }
                ForEach(groups) { group in
                    Section {
                        ForEach(group.lists) { list in
                            row(list)
                                .moveDisabled(list.category == nil)
                        }
                        .onMove { move(group.lists, from: $0, to: $1) }
                    } header: {
                        header(group)
                    } footer: {
                        if group.id == groups.last?.id {
                            Text(L("Antippen bearbeitet eine Liste, der Schalter blendet sie aus. Ausgeblendetes fehlt in der ganzen App, in Widgets und in der Zahl am App-Symbol. Nur die Suche findet es weiterhin.",
                                   "Tap a list to edit it, use the switch to hide it. Hidden lists are missing in the whole app, in widgets and in the badge on the app icon. Only search still finds them."))
                        }
                    }
                }
                // Im Spielmodus gibt es keinen Umschalter.
                if !hannahActive { workspaceSection }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Listen", "Lists"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Fertig", "Done"), action: onDone)
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewList = true
                    } label: {
                        Label(L("Neue Liste", "New list"), systemImage: "plus")
                    }
                }
            }
        }
        .sheet(item: $editingCategory) { CategoryEditorView(category: $0) }
        .sheet(isPresented: $showNewList) { CategoryEditorView(category: nil) }
        .onChange(of: "\(hiddenRaw)|\(workspacesEnabled)|\(countsWorkdays)|\(holidayRegion)") { DataCoordinator.shared.dataChanged() }
    }

    private var workspaceSection: some View {
        Section {
            Toggle(isOn: $workspacesEnabled.animation()) {
                SettingsText(L("Privat und Arbeit trennen", "Separate personal and work"),
                             detail: L("Umschalter oben in der Übersicht", "Switch at the top of the overview"))
            }
            if workspacesEnabled {
                Toggle(isOn: $countsWorkdays.animation()) {
                    SettingsText(L("Nur Arbeitstage zählen", "Count only workdays"),
                                 detail: L("Im Bereich Arbeit, ohne Wochenenden", "For work, without weekends"))
                }
                if countsWorkdays {
                    Picker(L("Feiertage", "Public holidays"), selection: region) {
                        ForEach([.weekendsOnly, .germany] + HolidayRegion.states + [.austria]) { Text($0.title).tag($0) }
                    }
                }
            }
        } footer: {
            Text(workspacesEnabled
                 ? L("Zu welchem Bereich eine Liste gehört, änderst du, indem du sie antippst. Umschalten kann auch ein Fokus: iPhone-Einstellungen, Fokus, einen Fokus wählen, „Filter hinzufügen“, \(AppInfo.name).",
                     "To change which space a list belongs to, tap it. A Focus can switch for you: iPhone Settings, Focus, choose a Focus, “Add Filter”, \(AppInfo.name).")
                 : L("Jede Liste gehört dann zu Privat, Arbeit oder beidem. Arbeit hat eigene, ruhigere Farben.",
                     "Every list then belongs to personal, work or both. Work has its own, calmer colors."))
        }
    }

    private var region: Binding<HolidayRegion> {
        Binding(get: { AppSettings.holidayRegion(raw: holidayRegion) }, set: { holidayRegion = $0.rawValue })
    }

    // MARK: Listen

    private struct ListRow: Identifiable {
        /// `nil` bei „Ohne Liste“ und bei Kalendern, die nur angezeigt werden.
        var category: ItemCategory?
        /// Nur bei Kalendern, die ohne eigene Liste angezeigt werden.
        var calendarID: String?
        let title: String
        let symbol: String
        let colorHex: String
        var count = 0
        var id: String { calendarID ?? category?.id.uuidString ?? "ohne" }
    }

    private struct ListGroup: Identifiable {
        let id: String
        let lists: [ListRow]
    }

    private func groups(_ counts: [UUID?: Int]) -> [ListGroup] {
        var calendars: [ListRow] = [], reminders: [ListRow] = [], own: [ListRow] = []
        for category in categories {
            let row = ListRow(category: category, title: category.name, symbol: category.symbolName, colorHex: category.colorHex, count: counts[category.id] ?? 0)
            switch mirror.link(forCategory: category.id)?.kind {
            case .event: calendars.append(row)
            case .reminder: reminders.append(row)
            case nil: own.append(row)
            }
        }
        calendars += shownOnly
        if let loose = counts[UUID?.none] {
            own.append(ListRow(title: L("Ohne Liste", "No list"), symbol: "tray", colorHex: ColorPalette.brandHex, count: loose))
        }
        return [
            ListGroup(id: L("Kalender", "Calendars"), lists: calendars),
            ListGroup(id: L("Erinnerungen", "Reminders"), lists: reminders),
            ListGroup(id: L("Eigene Listen", "My lists"), lists: own)
        ].filter { !$0.lists.isEmpty }
    }

    /// Feiertage, Geburtstage und andere Kalender, aus denen keine Einträge entstehen.
    private var shownOnly: [ListRow] {
        let links = mirror.links.filter(\.isShownOnly)
        guard !links.isEmpty, access.hasEventAccess else { return [] }
        let known = Dictionary(access.calendars(for: .event).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return links.compactMap { link in
            known[link.containerID].map {
                ListRow(calendarID: $0.id, title: $0.title, symbol: "calendar", colorHex: $0.colorHex ?? ColorPalette.brandHex)
            }
        }
    }

    private var activeCounts: [UUID?: Int] {
        let now = Date.now, calendar = AppFormat.calendar
        var result: [UUID?: Int] = [:]
        for item in items where item.schedule.isActive(now: now, calendar: calendar) {
            result[item.category?.id, default: 0] += 1
        }
        return result
    }

    private func row(_ list: ListRow) -> some View {
        HStack(spacing: 12) {
            if let category = list.category {
                Button {
                    editingCategory = category
                } label: {
                    label(list)
                }
                .buttonStyle(.plain)
                .accessibilityHint(L("Bearbeiten", "Edit"))
            } else {
                label(list)
            }
            Toggle(L("„\(list.title)“ anzeigen", "Show “\(list.title)”"), isOn: visibility(of: list))
                .labelsHidden()
        }
    }

    private func label(_ list: ListRow) -> some View {
        HStack(spacing: 12) {
            ItemIcon(symbol: list.symbol, colorHex: list.colorHex, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(list.title)
                    .foregroundStyle(isHidden(list) ? theme.ink2 : theme.ink)
                    .lineLimit(1)
                if workspacesEnabled && !hannahActive, let category = list.category {
                    Text(Workspace.title(raw: category.spaceRaw))
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                }
            }
            Spacer(minLength: 8)
            if list.calendarID == nil {
                Text("\(list.count)")
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
                    .accessibilityLabel(AppText.entries(list.count))
            } else {
                Text(L("nur im Kalender", "calendar only"))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func header(_ group: ListGroup) -> some View {
        let isAllHidden = group.lists.allSatisfy(isHidden)
        return HStack {
            SectionTitle(title: group.id)
            if group.lists.count > 1 {
                Button(isAllHidden ? L("Alle ein", "All on") : L("Alle aus", "All off")) {
                    withAnimation { set(group.lists, hidden: !isAllHidden) }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
                .textCase(nil)
            }
        }
    }

    // MARK: Sichtbarkeit

    private func isHidden(_ list: ListRow) -> Bool {
        if let id = list.calendarID { return HiddenLists(raw: hiddenCalendarsRaw).contains(calendar: id) }
        return HiddenLists(raw: hiddenRaw).contains(list.category?.id)
    }

    private func visibility(of list: ListRow) -> Binding<Bool> {
        let raw = list.calendarID == nil ? $hiddenRaw : $hiddenCalendarsRaw
        let calendarID = list.calendarID, categoryID = list.category?.id
        return Binding(
            get: {
                let hidden = HiddenLists(raw: raw.wrappedValue)
                return !(calendarID.map(hidden.contains(calendar:)) ?? hidden.contains(categoryID))
            },
            set: { isVisible in
                var hidden = HiddenLists(raw: raw.wrappedValue)
                if let calendarID { hidden.set(calendar: calendarID, hidden: !isVisible) } else { hidden.set(categoryID, hidden: !isVisible) }
                raw.wrappedValue = hidden.raw
            }
        )
    }

    private func set(_ lists: [ListRow], hidden isHidden: Bool) {
        var hidden = HiddenLists(raw: hiddenRaw), calendars = HiddenLists(raw: hiddenCalendarsRaw)
        for list in lists {
            if let id = list.calendarID { calendars.set(calendar: id, hidden: isHidden) } else { hidden.set(list.category?.id, hidden: isHidden) }
        }
        hiddenRaw = hidden.raw
        hiddenCalendarsRaw = calendars.raw
    }

    // MARK: Reihenfolge

    /// Die Listen einer Gruppe tauschen untereinander ihre Plätze.
    private func move(_ lists: [ListRow], from source: IndexSet, to destination: Int) {
        var ordered = lists
        ordered.move(fromOffsets: source, toOffset: destination)
        let slots = lists.compactMap { $0.category?.sortOrder }.sorted()
        for (category, slot) in zip(ordered.compactMap(\.category), slots) where category.sortOrder != slot { category.sortOrder = slot }
        ItemActions.save(context)
    }
}

/// Dieselbe Seite als Blatt, über das Filter-Symbol in Übersicht und Kalender.
struct ListSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ListSettingsView { dismiss() }
        }
        .presentationDetents([.medium, .large])
    }
}
