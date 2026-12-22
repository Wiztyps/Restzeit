import RestzeitCore
import SwiftData
import SwiftUI

/// Ansichten des Kalenders.
enum CalendarMode: CaseIterable, Hashable {
    /// Das Monatsraster, darunter die Tage ab der Auswahl mit allem, was ansteht.
    case month
    /// Nur Termine, alle kommenden untereinander.
    case list

    var title: String {
        switch self {
        case .month: return L("Monat", "Month")
        case .list: return L("Liste", "List")
        }
    }
}

/// Tage der Tagesliste und alles, was ihre Zeilen zum Zeichnen brauchen.
private struct Agenda {
    var planned: [AgendaItem] = []
    var items: [UUID: CountdownItem] = [:]
    var events: [String: OverlayEvent] = [:]
    var records: [UUID: CompletionRecord] = [:]

    var days: [AgendaDay] = []
    var overdue: [CountdownItem] = []
    /// Überfälliges steht nur über dem heutigen Tag.
    var showsOverdue = false
    var markers: [Date: [Color]] = [:]
    /// Bis hierhin reicht die Liste.
    var end: Date = .now
}

struct CalendarScreen: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router
    @Environment(MirrorService.self) private var mirror
    @Query(sort: \CountdownItem.dueDate) private var allItems: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspaceRaw = Workspace.personal.rawValue
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.hiddenCalendars, store: AppGroup.defaults) private var hiddenCalendarsRaw = ""
    /// So weit reicht die Tagesliste: derselbe Zeitraum, für den Termine übernommen werden.
    @AppStorage(SettingsKey.mirrorDays, store: AppGroup.defaults) private var days = 180

    @State private var mode = CalendarMode.month
    @State private var month: Date = .now
    @State private var selectedDay: Date = AppFormat.calendar.startOfDay(for: .now)
    @State private var editingItem: CountdownItem?
    @State private var showFilter = false
    /// Termine aus verbundenen Kalendern. Was davon einen eigenen Eintrag hat, fällt später weg.
    @State private var overlay: [OverlayEvent] = []

    private static let gridID = "monat"
    private var calendar: Calendar { AppFormat.calendar }

    /// Der gewählte Bereich, `nil` ohne Trennung in Privat und Arbeit.
    private var space: Workspace? {
        guard workspacesEnabled && !AppSettings.hannahActive else { return nil }
        return Workspace(rawValue: workspaceRaw) ?? .personal
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.calendarPath) {
            ScrollViewReader { proxy in
                TimelineView(.everyMinute) { timeline in
                    content(now: timeline.date)
                }
                .toolbar { toolbarContent(proxy) }
            }
            .navigationTitle(L("Kalender", "Calendar"))
            .navigationDestination(for: Route.self) { RouteDestination(route: $0) }
        }
        .sheet(item: $editingItem) { ItemEditorView(item: $0) }
        .sheet(isPresented: $showFilter) { ListFilterSheet(showsKinds: false) }
        .task(id: overlayKey) { await loadOverlay() }
    }

    private func content(now: Date) -> some View {
        let grid = MonthGrid(month: month, calendar: calendar)
        let agenda = mode == .month ? monthAgenda(grid: grid, now: now) : eventList(now: now)
        return List {
            Group {
                Section {
                    if mode == .month { monthCard(grid, agenda: agenda, now: now) }
                } header: {
                    SegmentBar(CalendarMode.allCases.map { ($0, $0.title) }, selection: $mode)
                        .bareHeader(top: 2, bottom: 12)
                }
                if agenda.showsOverdue { overdueSection(agenda.overdue, now: now) }
                ForEach(agenda.days) { daySection($0, agenda: agenda, now: now) }
                if agenda.days.isEmpty {
                    Section {
                        EmptyHint(title: L("Keine Termine", "No events"), systemImage: "calendar",
                                  message: L("Bis dahin steht nichts im Kalender.", "Nothing in the calendar until then."))
                    }
                }
                if hiddenCount > 0 { FilterHint(hiddenLists: hiddenCount, kind: .all) { showFilter = true } }
                AgendaEnd(date: agenda.end, onChange: mirror.links.isEmpty ? nil : { router.openSettings(.sync) })
            }
            .themedRows()
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(12)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .themedList()
        .pullToSync()
    }

    // MARK: Abschnitte

    private func monthCard(_ grid: MonthGrid, agenda: Agenda, now: Date) -> some View {
        MonthGridView(
            grid: grid,
            selectedDay: $selectedDay,
            markers: agenda.markers,
            overdueToday: !agenda.overdue.isEmpty,
            now: now,
            onMove: { changeMonth(by: $0) }
        )
        .id(Self.gridID)
        .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 8, trailing: 8))
        .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { value in
            guard abs(value.translation.width) > abs(value.translation.height) * 1.5 else { return }
            changeMonth(by: value.translation.width < 0 ? 1 : -1)
        })
    }

    private func overdueSection(_ items: [CountdownItem], now: Date) -> some View {
        Section {
            ForEach(items) { item in
                EntryLink(item: item, now: now) { editingItem = $0 }
            }
        } header: {
            SectionTitle(title: OverviewSectionKind.overdue.title, detail: "\(items.count)", tint: theme.over)
        }
    }

    private func daySection(_ day: AgendaDay, agenda: Agenda, now: Date) -> some View {
        Section {
            // Leer kommt nur der gewählte Tag vor.
            if day.slots.isEmpty {
                Text(emptyText(for: day.date, belowOverdue: agenda.showsOverdue, now: now))
                    .foregroundStyle(theme.ink2)
            }
            ForEach(day.slots) { slot in
                row(slot, agenda: agenda)
            }
        } header: {
            SectionTitle(title: AppFormat.fullDay(day.date, now: now), detail: AppText.relativeDays(calendar.dayDistance(from: now, to: day.date)))
        }
    }

    private func row(_ slot: AgendaSlot, agenda: Agenda) -> some View {
        var item: CountdownItem?, event: OverlayEvent?, record: CompletionRecord?
        switch slot.item.source {
        case .entry(let id): item = agenda.items[id]
        case .event(let id): event = agenda.events[id]
        case .completion(let id):
            record = agenda.records[id]
            item = record?.item
        }
        return AgendaRow(slot: slot, item: item, event: event, record: record) { editingItem = $0 }
    }

    private func emptyText(for day: Date, belowOverdue: Bool, now: Date) -> String {
        if belowOverdue { return L("Sonst steht heute nichts an.", "Nothing else today.") }
        return calendar.isDate(day, inSameDayAs: now) ? L("Heute steht nichts an.", "Nothing today.") : L("Keine Termine an diesem Tag.", "Nothing on this day.")
    }

    // MARK: Leiste

    @ToolbarContentBuilder
    private func toolbarContent(_ proxy: ScrollViewProxy) -> some ToolbarContent {
        if mode == .month {
            ToolbarItem(placement: .topBarLeading) {
                Button(L("Heute", "Today")) {
                    withAnimation {
                        month = .now
                        selectedDay = calendar.startOfDay(for: .now)
                        // Von weit unten in der Tagesliste zurück zum Monat. Weiter als ganz nach oben geht es nicht.
                        proxy.scrollTo(Self.gridID, anchor: .bottom)
                    }
                }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            FilterButton(isActive: hiddenCount > 0) { showFilter = true }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                router.addItem(date: mode == .month ? selectedDay : nil)
            } label: {
                Label(L("Neuer Eintrag", "New entry"), systemImage: "plus")
            }
        }
    }

    private func changeMonth(by value: Int) {
        withAnimation(.easeInOut(duration: 0.2)) {
            month = calendar.date(byAdding: .month, value: value, to: month) ?? month
            // Auswahl in den neuen Monat legen (heute, falls sichtbar, sonst der 1.).
            if calendar.isDate(.now, equalTo: month, toGranularity: .month) {
                selectedDay = calendar.startOfDay(for: .now)
            } else if let first = calendar.dateInterval(of: .month, for: month)?.start {
                selectedDay = first
            }
        }
    }

    // MARK: Daten

    private func monthAgenda(grid: MonthGrid, now: Date) -> Agenda {
        let reach = AgendaPlanner.interval(from: selectedDay, days: max(7, days), calendar: calendar)
        // Raster und Tagesliste überschneiden sich, deshalb nur einmal suchen.
        let span = DateInterval(start: min(grid.interval.start, reach.start), end: max(grid.interval.end, reach.end))
        var agenda = collect(in: span, eventsOnly: false, now: now)
        let all = AgendaPlanner.days(agenda.planned, in: span, calendar: calendar)
        agenda.end = reach.end
        for day in all where day.date <= grid.interval.end { agenda.markers[day.date] = colors(of: day, in: agenda) }

        var list = all.filter { $0.date >= selectedDay && $0.date <= reach.end }
        // Der gewählte Tag steht immer da, auch wenn er frei ist.
        if list.first?.date != selectedDay { list.insert(AgendaDay(date: selectedDay, slots: []), at: 0) }
        if calendar.isDate(selectedDay, inSameDayAs: now) && !agenda.overdue.isEmpty {
            agenda.showsOverdue = true
            // Was heute früh fällig war, steht schon unter „Überfällig“.
            let overdue = Set(agenda.overdue.map(\.id))
            list[0].slots.removeAll { slot in
                guard case .entry(let id) = slot.item.source, overdue.contains(id), let item = agenda.items[id] else { return false }
                return calendar.isDate(slot.item.start, inSameDayAs: item.dueDate)
            }
        }
        agenda.days = list
        return agenda
    }

    private func eventList(now: Date) -> Agenda {
        let reach = AgendaPlanner.interval(from: now, days: max(7, days), calendar: calendar)
        var agenda = collect(in: reach, eventsOnly: true, now: now)
        agenda.end = reach.end
        agenda.days = AgendaPlanner.days(agenda.planned, in: reach, once: true, calendar: calendar)
        return agenda
    }

    /// Sammelt Einträge, Termine aus iOS und Erledigtes. Nichts davon doppelt.
    private func collect(in interval: DateInterval, eventsOnly: Bool, now: Date) -> Agenda {
        struct Occurrence: Hashable {
            let key: String
            let day: Date
        }
        let hidden = HiddenLists(raw: hiddenRaw), space = space
        var agenda = Agenda()
        var known: Set<Occurrence> = [], skipped: Set<String> = []
        for item in allItems {
            let isVisible = (space?.contains(item.workspaceRaw) ?? true) && !hidden.hides(item) && (!eventsOnly || item.kind == .event)
            guard isVisible else {
                // Ausgeblendetes darf auch nicht als Termin aus dem iOS-Kalender zurückkommen.
                if let key = item.sourceIdentifier { skipped.insert(key) }
                continue
            }
            let schedule = item.schedule
            if schedule.state(now: now, calendar: calendar) == .overdue { agenda.overdue.append(item) }
            let found = AgendaPlanner.items(
                id: item.id, title: item.title, schedule: schedule, durationMinutes: item.durationMinutes,
                in: interval, now: now, calendar: calendar
            )
            if !found.isEmpty {
                agenda.items[item.id] = item
                agenda.planned += found
                if let key = item.sourceIdentifier {
                    for one in found { known.insert(Occurrence(key: key, day: calendar.startOfDay(for: one.start))) }
                }
            }
            guard !eventsOnly && interval.start <= now else { continue }
            for record in item.completions ?? [] where interval.contains(record.completedAt) {
                agenda.records[record.id] = record
                agenda.planned.append(AgendaItem(
                    source: .completion(record.id), title: item.title, start: record.completedAt, end: record.completedAt, isAllDay: false
                ))
            }
        }
        for event in overlay where !skipped.contains(event.key) {
            guard !known.contains(Occurrence(key: event.key, day: calendar.startOfDay(for: event.start))) else { continue }
            agenda.events[event.id] = event
            agenda.planned.append(AgendaItem(
                eventID: event.id, title: event.title, start: event.start, end: event.end, isAllDay: event.isAllDay, calendar: calendar
            ))
        }
        return agenda
    }

    private func colors(of day: AgendaDay, in agenda: Agenda) -> [Color] {
        day.slots.lazy.filter { !$0.isCompletion }.prefix(3).map { slot in
            switch slot.item.source {
            case .entry(let id): return Color.list(agenda.items[id]?.displayColorHex ?? ColorPalette.brandHex)
            case .event(let id): return Color.list(agenda.events[id]?.colorHex ?? ColorPalette.brandHex)
            case .completion: return .clear
            }
        }
    }

    // MARK: Ausgeblendetes

    private var hiddenCount: Int {
        let lists = HiddenLists(raw: hiddenRaw), calendars = HiddenLists(raw: hiddenCalendarsRaw)
        var count = calendars.isEmpty ? 0 : mirror.links.filter { $0.isShownOnly && calendars.contains(calendar: $0.containerID) }.count
        if !lists.isEmpty {
            count += categories.filter { lists.contains($0.id) && (space?.contains($0.spaceRaw) ?? true) }.count
            if lists.contains(nil) { count += 1 }
        }
        return count
    }

    // MARK: Termine aus iOS

    /// Kalender, deren Termine hier stehen: ohne ausgeblendete und ohne die des anderen Bereichs.
    private var calendarIDs: Set<String> {
        let lists = HiddenLists(raw: hiddenRaw), calendars = HiddenLists(raw: hiddenCalendarsRaw)
        let spaces = Dictionary(categories.map { ($0.id, $0.spaceRaw) }, uniquingKeysWith: { first, _ in first })
        return Set(mirror.links.filter { link in
            guard link.kind == .event else { return false }
            if link.isShownOnly { return !calendars.contains(calendar: link.containerID) }
            guard let list = link.categoryID else { return true }
            return !lists.contains(list) && (space?.contains(spaces[list] ?? "") ?? true)
        }.map(\.containerID))
    }

    /// Reicht für jeden Tag im Raster: Beim Antippen eines Tages muss nichts nachgeladen werden.
    private var overlayInterval: DateInterval {
        guard mode == .month else { return AgendaPlanner.interval(from: .now, days: max(7, days), calendar: calendar) }
        let grid = MonthGrid(month: month, calendar: calendar).interval
        return DateInterval(start: grid.start, end: AgendaPlanner.interval(from: grid.end, days: max(7, days), calendar: calendar).end)
    }

    /// Lädt neu, wenn sich Ansicht, Monat, Zeitraum, Auswahl der Kalender oder der Stand des Abgleichs ändert.
    private var overlayKey: String {
        let interval = overlayInterval
        return [
            "\(interval.start.timeIntervalSince1970)", "\(interval.end.timeIntervalSince1970)", calendarIDs.sorted().joined(separator: ","),
            "\(scenePhase == .active)", "\(mirror.lastSync?.timeIntervalSince1970 ?? 0)"
        ].joined(separator: "|")
    }

    private func loadOverlay() async {
        let ids = calendarIDs
        guard !ids.isEmpty else {
            overlay = []
            return
        }
        let access = CalendarImportService.shared
        access.refreshStatus()
        guard access.hasEventAccess else { return }
        let interval = overlayInterval
        let box = MirrorReader.StoreBox(store: access.store)
        let events = await Task.detached(priority: .userInitiated) {
            OverlayReader.events(calendarIDs: ids, interval: interval, box: box)
        }.value
        if !Task.isCancelled { overlay = events }
    }
}

// MARK: - Monatsraster

/// Die sichtbaren Tage eines Monats (vollständige Wochen).
struct MonthGrid {
    let monthStart: Date
    let days: [Date]
    let interval: DateInterval

    init(month: Date, calendar: Calendar) {
        let monthInterval = calendar.dateInterval(of: .month, for: month)
            ?? DateInterval(start: calendar.startOfDay(for: month), duration: 31 * 86_400)
        monthStart = monthInterval.start
        let weekday = calendar.component(.weekday, from: monthInterval.start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        let gridStart = calendar.date(byAdding: .day, value: -leading, to: monthInterval.start) ?? monthInterval.start
        let daysInMonth = calendar.range(of: .day, in: .month, for: monthInterval.start)?.count ?? 30
        let total = Int((Double(leading + daysInMonth) / 7).rounded(.up)) * 7
        var days: [Date] = []
        for offset in 0..<total {
            if let day = calendar.date(byAdding: .day, value: offset, to: gridStart) {
                days.append(day)
            }
        }
        self.days = days
        let end = calendar.date(byAdding: .day, value: total, to: gridStart) ?? monthInterval.end
        interval = DateInterval(start: gridStart, end: max(gridStart, end.addingTimeInterval(-1)))
    }
}

struct MonthGridView: View {
    @Environment(\.theme) private var theme
    let grid: MonthGrid
    @Binding var selectedDay: Date
    let markers: [Date: [Color]]
    let overdueToday: Bool
    let now: Date
    /// Einen Monat vor oder zurück.
    let onMove: (Int) -> Void

    private var calendar: Calendar { AppFormat.calendar }
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 0), count: 7) }

    private var weekdaySymbols: [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first]).map { $0.replacingOccurrences(of: ".", with: "") }
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                Text(AppFormat.monthTitle(grid.monthStart))
                    .font(.headline)
                    .foregroundStyle(theme.ink)
                    .padding(.leading, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                step(-1, L("Vorheriger Monat", "Previous month"), "chevron.left")
                step(1, L("Nächster Monat", "Next month"), "chevron.right")
            }
            HStack(spacing: 0) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.ink2)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(grid.days, id: \.self) { day in
                    dayCell(day)
                }
            }
        }
    }

    private func step(_ value: Int, _ label: String, _ symbol: String) -> some View {
        Button {
            onMove(value)
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(theme.accent)
                .frame(width: 44, height: 38)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func dayCell(_ day: Date) -> some View {
        let isToday = calendar.isDate(day, inSameDayAs: now)
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let inMonth = calendar.isDate(day, equalTo: grid.monthStart, toGranularity: .month)
        let colors = markers[calendar.startOfDay(for: day)] ?? []
        let shape = RoundedRectangle(cornerRadius: theme.layout == .playful ? 17 : theme.controlRadius - 1, style: .continuous)

        return Button {
            selectedDay = calendar.startOfDay(for: day)
        } label: {
            VStack(spacing: 2) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? theme.onMain : (isToday ? theme.accent : theme.ink))
                    .frame(width: 33, height: 33)
                    .background {
                        if isSelected {
                            shape.fill(theme.main)
                        } else if isToday {
                            shape.strokeBorder(theme.accent, lineWidth: 1.5)
                        }
                    }
                HStack(spacing: 3) {
                    if isToday && overdueToday {
                        Circle().fill(theme.over).frame(width: 5, height: 5)
                    }
                    ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                        Circle().fill(color).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 1)
            .contentShape(Rectangle())
            .opacity(inMonth ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText(day: day, count: colors.count))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func accessibilityText(day: Date, count: Int) -> String {
        let date = AppFormat.dates.medium(day)
        switch count {
        case 0: return date
        case 1: return L("\(date), 1 Termin", "\(date), 1 event")
        default: return L("\(date), \(count) oder mehr Termine", "\(date), \(count) or more events")
        }
    }
}
