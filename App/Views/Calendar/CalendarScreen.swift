import RestzeitCore
import SwiftData
import SwiftUI

/// Ein Termin an einem Kalendertag.
struct DayEntry: Identifiable {
    let item: CountdownItem
    let date: Date
    var id: String { "\(item.id.uuidString)-\(date.timeIntervalSince1970)" }
}

/// Eine Erledigung an einem Kalendertag.
struct DayCompletion: Identifiable {
    let item: CountdownItem
    let record: CompletionRecord
    var id: UUID { record.id }
}

struct CalendarScreen: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router
    @Environment(MirrorService.self) private var mirror
    @Query(sort: \CountdownItem.dueDate) private var allItems: [CountdownItem]

    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspaceRaw = Workspace.personal.rawValue

    @State private var month: Date = .now
    @State private var selectedDay: Date = AppFormat.calendar.startOfDay(for: .now)
    @State private var editingItem: CountdownItem?
    /// Termine aus verbundenen Kalendern, die keinen eigenen Eintrag haben.
    @State private var overlay: [OverlayEvent] = []

    private var calendar: Calendar { AppFormat.calendar }

    private var items: [CountdownItem] {
        guard workspacesEnabled && !AppSettings.hannahActive else { return allItems }
        let workspace = Workspace(rawValue: workspaceRaw) ?? .personal
        return allItems.filter { workspace.contains($0.workspaceRaw) }
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.calendarPath) {
            TimelineView(.everyMinute) { timeline in
                content(now: timeline.date)
            }
            .navigationTitle(AppFormat.monthTitle(month))
            .toolbar { toolbarContent }
            .navigationDestination(for: Route.self) { RouteDestination(route: $0) }
        }
        .sheet(item: $editingItem) { ItemEditorView(item: $0) }
        .task(id: overlayKey) { await loadOverlay() }
    }

    private func content(now: Date) -> some View {
        let grid = MonthGrid(month: month, calendar: calendar)
        let visible = items
        let entries = entriesByDay(visible, in: grid.interval, now: now)
        let events = overlayByDay(without: entries)
        let day = calendar.startOfDay(for: selectedDay)
        return List {
            Group {
                Section {
                    MonthGridView(
                        grid: grid,
                        selectedDay: $selectedDay,
                        markers: markers(entries: entries, events: events),
                        overdueToday: visible.contains { $0.state(now: now) == .overdue },
                        now: now
                    )
                    .listRowInsets(EdgeInsets(top: 12, leading: 8, bottom: 8, trailing: 8))
                    .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) * 1.5 else { return }
                        changeMonth(by: value.translation.width < 0 ? 1 : -1)
                    })
                }
                agenda(visible, entries: entries[day] ?? [], events: events[day] ?? [], now: now)
            }
            .themedRows()
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(12)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .themedList()
        .pullToSync()
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(L("Heute", "Today")) {
                withAnimation {
                    month = .now
                    selectedDay = calendar.startOfDay(for: .now)
                }
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                changeMonth(by: -1)
            } label: {
                Label(L("Vorheriger Monat", "Previous month"), systemImage: "chevron.left")
            }
            Button {
                changeMonth(by: 1)
            } label: {
                Label(L("Nächster Monat", "Next month"), systemImage: "chevron.right")
            }
            Button {
                router.addItem(date: selectedDay)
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

    // MARK: Tagesliste

    @ViewBuilder
    private func agenda(_ visible: [CountdownItem], entries: [DayEntry], events: [OverlayEvent], now: Date) -> some View {
        let isToday = calendar.isDate(selectedDay, inSameDayAs: now)
        let overdue = isToday ? visible.filter { $0.state(now: now) == .overdue } : []
        let completions = completionsOn(selectedDay, items: visible)

        if !overdue.isEmpty {
            Section {
                ForEach(overdue) { entryRow(item: $0, date: $0.dueDate, now: now) }
            } header: {
                SectionTitle(title: OverviewSectionKind.overdue.title, detail: "\(overdue.count)", tint: theme.over)
            }
        }

        Section {
            if entries.isEmpty && events.isEmpty {
                Text(isToday ? L("Heute steht nichts an.", "Nothing today.") : L("Keine Termine an diesem Tag.", "Nothing on this day."))
                    .foregroundStyle(theme.ink2)
            }
            ForEach(entries) { entryRow(item: $0.item, date: $0.date, now: now) }
            ForEach(events) { OverlayRow(event: $0, day: selectedDay) }
        } header: {
            SectionTitle(title: AppFormat.fullDay(selectedDay), detail: AppText.relativeDays(calendar.dayDistance(from: now, to: selectedDay)))
        }

        if !completions.isEmpty {
            Section {
                ForEach(completions) { completion in
                    NavigationLink(value: Route.item(completion.item.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: completion.record.wasSkipped ? "forward" : "checkmark.circle.fill")
                                .foregroundStyle(completion.record.wasSkipped ? theme.ink2 : theme.good)
                                .frame(width: 24)
                            Text(completion.item.title)
                                .foregroundStyle(theme.ink)
                        }
                    }
                }
            } header: {
                SectionTitle(title: L("An diesem Tag erledigt", "Done on this day"), detail: "\(completions.count)")
            }
        }
    }

    private func entryRow(item: CountdownItem, date: Date, now: Date) -> some View {
        ZStack {
            NavigationLink(value: Route.item(item.id)) { EmptyView() }
                .opacity(0)
            EntryRow(item: item, now: now, canComplete: calendar.isDate(date, equalTo: item.dueDate, toGranularity: .minute))
        }
        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
        .contextMenu {
            ItemContextMenu(item: item) { editingItem = item }
        }
    }

    // MARK: Daten

    private func entriesByDay(_ items: [CountdownItem], in interval: DateInterval, now: Date) -> [Date: [DayEntry]] {
        var result: [Date: [DayEntry]] = [:]
        for item in items where item.hasDueDate {
            for date in item.schedule.occurrences(in: interval, now: now, calendar: calendar, limit: 62) {
                // Mehrtägiges steht an jedem Tag.
                let days = item.isAllDay ? max(1, item.durationMinutes / 1440) : 1
                for offset in 0..<min(days, 62) {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: date)) else { continue }
                    result[day, default: []].append(DayEntry(item: item, date: date))
                }
            }
        }
        for key in Array(result.keys) {
            result[key]?.sort { lhs, rhs in
                if lhs.item.isAllDay != rhs.item.isAllDay { return lhs.item.isAllDay }
                return lhs.date == rhs.date ? lhs.item.title < rhs.item.title : lhs.date < rhs.date
            }
        }
        return result
    }

    /// Was am selben Tag schon als Eintrag dasteht, erscheint nicht noch einmal.
    private func overlayByDay(without entries: [Date: [DayEntry]]) -> [Date: [OverlayEvent]] {
        var result: [Date: [OverlayEvent]] = [:]
        for event in overlay {
            var day = calendar.startOfDay(for: event.start)
            let last = calendar.startOfDay(for: max(event.start, event.end.addingTimeInterval(-1)))
            var count = 0
            while day <= last && count < 62 {
                let isEntry = entries[day]?.contains { $0.item.sourceIdentifier == event.key } ?? false
                if !isEntry { result[day, default: []].append(event) }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
                count += 1
            }
        }
        return result
    }

    private func markers(entries: [Date: [DayEntry]], events: [Date: [OverlayEvent]]) -> [Date: [Color]] {
        var result = entries.mapValues { list in list.prefix(3).map { Color.list($0.item.displayColorHex) } }
        for (day, list) in events {
            let free = 3 - (result[day]?.count ?? 0)
            if free > 0 { result[day, default: []] += list.prefix(free).map { Color.list($0.colorHex) } }
        }
        return result
    }

    private func completionsOn(_ day: Date, items: [CountdownItem]) -> [DayCompletion] {
        var result: [DayCompletion] = []
        for item in items {
            for record in item.completions ?? [] where calendar.isDate(record.completedAt, inSameDayAs: day) {
                result.append(DayCompletion(item: item, record: record))
            }
        }
        return result.sorted { $0.record.completedAt < $1.record.completedAt }
    }

    // MARK: Termine aus iOS

    /// Lädt neu, wenn sich Monat, Auswahl der Kalender oder der Stand des Abgleichs ändert.
    private var overlayKey: String {
        let start = calendar.dateInterval(of: .month, for: month)?.start ?? month
        return "\(start.timeIntervalSince1970)|\(mirror.shownCalendarIDs.sorted().joined(separator: ","))|\(scenePhase == .active)|\(mirror.lastSync?.timeIntervalSince1970 ?? 0)"
    }

    private func loadOverlay() async {
        let ids = mirror.shownCalendarIDs
        guard !ids.isEmpty else {
            overlay = []
            return
        }
        let access = CalendarImportService.shared
        access.refreshStatus()
        guard access.hasEventAccess else { return }
        let interval = MonthGrid(month: month, calendar: calendar).interval
        let box = MirrorReader.StoreBox(store: access.store)
        let events = await Task.detached(priority: .userInitiated) {
            OverlayReader.events(calendarIDs: ids, interval: interval, box: box)
        }.value
        if !Task.isCancelled { overlay = events }
    }
}

/// Termin aus einem iOS-Kalender, der nur angezeigt wird.
private struct OverlayRow: View {
    @Environment(\.theme) private var theme
    let event: OverlayEvent
    let day: Date

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(Color.list(event.colorHex))
                .frame(width: 4, height: 34)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                Label([event.calendarTitle, event.location].filter { !$0.isEmpty }.joined(separator: " · "), systemImage: "calendar")
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(time)
                .font(.callout.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(theme.ink2)
        }
        .padding(.vertical, 5)
        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
        .accessibilityElement(children: .combine)
    }

    private var time: String {
        if event.isAllDay || !AppFormat.calendar.isDate(event.start, inSameDayAs: day) { return L("ganztägig", "all day") }
        return AppFormat.dates.time(event.start)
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

    private var calendar: Calendar { AppFormat.calendar }
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 0), count: 7) }

    private var weekdaySymbols: [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first]).map { $0.replacingOccurrences(of: ".", with: "") }
    }

    var body: some View {
        VStack(spacing: 6) {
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

    private func dayCell(_ day: Date) -> some View {
        let isToday = calendar.isDate(day, inSameDayAs: now)
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let inMonth = calendar.isDate(day, equalTo: grid.monthStart, toGranularity: .month)
        let colors = markers[calendar.startOfDay(for: day)] ?? []
        let shape = RoundedRectangle(cornerRadius: theme.layout == .playful ? 17 : theme.controlRadius - 1, style: .continuous)

        return Button {
            selectedDay = calendar.startOfDay(for: day)
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? theme.onMain : (isToday ? theme.accent : theme.ink))
                    .frame(width: 34, height: 34)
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
            .padding(.vertical, 2)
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
