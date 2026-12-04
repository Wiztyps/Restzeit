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

private struct NewItemRequest: Identifiable {
    let id = UUID()
    let date: Date
}

struct CalendarScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]

    @State private var month: Date = .now
    @State private var selectedDay: Date = AppFormat.calendar.startOfDay(for: .now)
    @State private var newItemRequest: NewItemRequest?
    @State private var editingItem: CountdownItem?

    private var calendar: Calendar { AppFormat.calendar }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.calendarPath) {
            TimelineView(.everyMinute) { timeline in
                let now = timeline.date
                let grid = MonthGrid(month: month, calendar: calendar)
                let entries = entriesByDay(in: grid.interval, now: now)
                List {
                    Section {
                        monthHeader
                        MonthGridView(
                            grid: grid,
                            selectedDay: $selectedDay,
                            markers: entries.mapValues { list in list.prefix(3).map { Color(hex: $0.item.displayColorHex) } },
                            overdueToday: hasOverdue(now: now),
                            now: now
                        )
                        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 12, trailing: 8))
                    }
                    agenda(entries: entries[calendar.startOfDay(for: selectedDay)] ?? [], now: now)
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Kalender")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Heute") {
                        withAnimation {
                            month = .now
                            selectedDay = calendar.startOfDay(for: .now)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        router.showingImport = true
                    } label: {
                        Label("Aus Kalender übernehmen", systemImage: "calendar.badge.plus")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newItemRequest = NewItemRequest(date: selectedDay)
                    } label: {
                        Label("Neuer Eintrag", systemImage: "plus")
                    }
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .item(let id):
                    ItemDetailLoader(itemID: id)
                }
            }
            .sheet(item: $newItemRequest) { request in
                ItemEditorView(item: nil, initialDate: request.date)
            }
            .sheet(item: $editingItem) { item in
                ItemEditorView(item: item)
            }
        }
    }

    // MARK: Monatskopf

    private var monthHeader: some View {
        HStack {
            Button {
                changeMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Vorheriger Monat")
            Spacer()
            Text(AppFormat.monthTitle(month))
                .font(.headline)
            Spacer()
            Button {
                changeMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Nächster Monat")
        }
        .buttonStyle(.borderless)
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
    private func agenda(entries: [DayEntry], now: Date) -> some View {
        let isToday = calendar.isDate(selectedDay, inSameDayAs: now)
        let overdue = isToday ? overdueItems(now: now) : []
        let completions = completionsOn(selectedDay)

        if !overdue.isEmpty {
            Section("Überfällig") {
                ForEach(overdue) { item in
                    entryRow(item: item, date: item.dueDate, now: now)
                }
            }
        }

        Section {
            if entries.isEmpty {
                Text(isToday ? "Heute steht nichts an." : "Keine Termine an diesem Tag.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(entries) { entry in
                    entryRow(item: entry.item, date: entry.date, now: now)
                }
            }
        } header: {
            Text(AppFormat.dates.medium(selectedDay))
        } footer: {
            Button {
                newItemRequest = NewItemRequest(date: selectedDay)
            } label: {
                Label("Eintrag an diesem Tag", systemImage: "plus.circle")
                    .font(.footnote.weight(.medium))
            }
            .padding(.top, 4)
        }

        if !completions.isEmpty {
            Section("Erledigt an diesem Tag") {
                ForEach(completions) { completion in
                    NavigationLink(value: Route.item(completion.item.id)) {
                        HStack(spacing: 12) {
                            ItemIcon(symbol: completion.item.symbolName, colorHex: completion.item.displayColorHex, size: 30)
                            Text(completion.item.title)
                            Spacer()
                            Image(systemName: completion.record.wasSkipped ? "forward" : "checkmark.circle.fill")
                                .foregroundStyle(completion.record.wasSkipped ? Color.secondary : Color.green)
                        }
                    }
                }
            }
        }
    }

    private func entryRow(item: CountdownItem, date: Date, now: Date) -> some View {
        NavigationLink(value: Route.item(item.id)) {
            HStack(spacing: 12) {
                VStack(spacing: 0) {
                    Text(item.isAllDay ? "ganzt." : AppFormat.dates.time(date))
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .frame(width: 48, alignment: .leading)
                ItemRow(item: item, now: now, showsCompleteButton: calendar.isDate(date, equalTo: item.dueDate, toGranularity: .minute))
            }
        }
        .contextMenu {
            ItemContextMenu(item: item) { editingItem = item }
        }
    }

    // MARK: Daten

    private func entriesByDay(in interval: DateInterval, now: Date) -> [Date: [DayEntry]] {
        var result: [Date: [DayEntry]] = [:]
        for item in items {
            let dates = item.schedule.occurrences(in: interval, now: now, calendar: calendar, limit: 62)
            for date in dates {
                result[calendar.startOfDay(for: date), default: []].append(DayEntry(item: item, date: date))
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

    private func overdueItems(now: Date) -> [CountdownItem] {
        items.filter { $0.state(now: now) == .overdue }
    }

    private func hasOverdue(now: Date) -> Bool {
        items.contains { $0.state(now: now) == .overdue }
    }

    private func completionsOn(_ day: Date) -> [DayCompletion] {
        var result: [DayCompletion] = []
        for item in items {
            for record in item.completions ?? [] where calendar.isDate(record.completedAt, inSameDayAs: day) {
                result.append(DayCompletion(item: item, record: record))
            }
        }
        return result.sorted { $0.record.completedAt < $1.record.completedAt }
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
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 4) {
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

        return Button {
            selectedDay = calendar.startOfDay(for: day)
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(dayColor(isToday: isToday, isSelected: isSelected, inMonth: inMonth))
                    .frame(width: 34, height: 34)
                    .background {
                        if isSelected {
                            Circle().fill(isToday ? Color.red : Color.brand)
                        } else if isToday {
                            Circle().stroke(Color.red, lineWidth: 1.5)
                        }
                    }
                HStack(spacing: 3) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                        Circle()
                            .fill(color)
                            .frame(width: 5, height: 5)
                    }
                    if isToday && overdueToday {
                        Image(systemName: "exclamationmark")
                            .font(.system(size: 7, weight: .black))
                            .foregroundStyle(.red)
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

    private func dayColor(isToday: Bool, isSelected: Bool, inMonth: Bool) -> Color {
        if isSelected { return .white }
        if isToday { return .red }
        return .primary
    }

    private func accessibilityText(day: Date, count: Int) -> String {
        let date = AppFormat.dates.medium(day)
        switch count {
        case 0: return date
        case 1: return "\(date), 1 Termin"
        default: return "\(date), \(count) oder mehr Termine"
        }
    }
}
