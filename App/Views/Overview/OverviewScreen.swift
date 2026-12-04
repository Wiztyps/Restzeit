import RestzeitCore
import SwiftData
import SwiftUI

/// Abschnitt der Übersicht.
struct OverviewSection: Identifiable {
    let id: String
    let title: String
    var items: [CountdownItem]
}

enum KindFilter: String, CaseIterable, Identifiable {
    case all, tasks, events
    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Alle"
        case .tasks: return "Aufgaben"
        case .events: return "Ereignisse"
        }
    }
}

/// Gruppiert Einträge nach Dringlichkeit.
enum OverviewGrouping {
    static func sections(for items: [CountdownItem], now: Date, showCompleted: Bool) -> [OverviewSection] {
        let calendar = AppFormat.calendar
        var pinned: [CountdownItem] = []
        var overdue: [CountdownItem] = []
        var today: [CountdownItem] = []
        var tomorrow: [CountdownItem] = []
        var week: [CountdownItem] = []
        var month: [CountdownItem] = []
        var later: [CountdownItem] = []
        var past: [CountdownItem] = []
        var completed: [CountdownItem] = []
        var dueDates: [UUID: Date] = [:]

        for item in items {
            let schedule = item.schedule
            let due = schedule.effectiveDueDate(now: now, calendar: calendar)
            dueDates[item.id] = due
            let state = schedule.state(now: now, calendar: calendar)
            if item.isPinned && (state != .completed) {
                pinned.append(item)
                continue
            }
            switch state {
            case .completed:
                completed.append(item)
            case .overdue:
                overdue.append(item)
            case .today:
                today.append(item)
            case .past:
                past.append(item)
            case .upcoming:
                let days = calendar.dayDistance(from: now, to: due)
                if days <= 1 {
                    tomorrow.append(item)
                } else if days <= 7 {
                    week.append(item)
                } else if days <= 31 {
                    month.append(item)
                } else {
                    later.append(item)
                }
            }
        }

        func ascending(_ list: [CountdownItem]) -> [CountdownItem] {
            list.sorted { lhs, rhs in
                let left = dueDates[lhs.id] ?? lhs.dueDate
                let right = dueDates[rhs.id] ?? rhs.dueDate
                return left == right ? lhs.title.localizedCompare(rhs.title) == .orderedAscending : left < right
            }
        }

        var sections: [OverviewSection] = []
        func add(_ id: String, _ title: String, _ list: [CountdownItem]) {
            if !list.isEmpty { sections.append(OverviewSection(id: id, title: title, items: list)) }
        }
        add("pinned", "Angeheftet", ascending(pinned))
        add("overdue", "Überfällig", ascending(overdue))
        add("today", "Heute", ascending(today))
        add("tomorrow", "Morgen", ascending(tomorrow))
        add("week", "Nächste 7 Tage", ascending(week))
        add("month", "Nächste 30 Tage", ascending(month))
        add("later", "Später", ascending(later))
        add("past", "Vergangen", ascending(past).reversed())
        if showCompleted {
            add("completed", "Erledigt & archiviert", completed.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) })
        }
        return sections
    }
}

struct OverviewScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts

    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @AppStorage(SettingsKey.showCompleted, store: AppGroup.defaults) private var showCompleted = false
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue

    @State private var searchText = ""
    @State private var kindFilter: KindFilter = .all
    @State private var categoryFilter: UUID?
    @State private var editingItem: CountdownItem?

    private var style: CountdownStyle { CountdownStyle(rawValue: styleRaw) ?? .days }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.overviewPath) {
            TimelineView(.everyMinute) { timeline in
                content(now: timeline.date)
            }
            .navigationTitle("Restzeit")
            .searchable(text: $searchText, prompt: "Einträge durchsuchen")
            .toolbar { toolbarContent }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .item(let id):
                    ItemDetailLoader(itemID: id)
                }
            }
            .sheet(item: $editingItem) { item in
                ItemEditorView(item: item)
            }
        }
    }

    // MARK: Inhalt

    @ViewBuilder
    private func content(now: Date) -> some View {
        if items.isEmpty {
            emptyState
        } else {
            let filtered = filteredItems
            let sections = OverviewGrouping.sections(for: filtered, now: now, showCompleted: showCompleted || !searchText.isEmpty)
            List {
                Section {
                    SummaryHeader(items: items, now: now)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    filterBar
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        .listRowBackground(Color.clear)
                }
                .listSectionSeparator(.hidden)

                if sections.isEmpty {
                    Section {
                        ContentUnavailableView(
                            searchText.isEmpty ? "Nichts gefunden" : "Keine Treffer",
                            systemImage: "line.3.horizontal.decrease.circle",
                            description: Text(searchText.isEmpty
                                              ? "Für diesen Filter gibt es keine Einträge."
                                              : "Für „\(searchText)“ gibt es keine Einträge.")
                        )
                    }
                }

                ForEach(sections) { section in
                    Section {
                        ForEach(section.items) { item in
                            row(for: item, now: now)
                        }
                    } header: {
                        HStack {
                            Text(section.title)
                            Spacer()
                            Text("\(section.items.count)")
                                .monospacedDigit()
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func row(for item: CountdownItem, now: Date) -> some View {
        NavigationLink(value: Route.item(item.id)) {
            ItemRow(item: item, now: now, style: style)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if item.kind == .task && !item.isCompleted {
                Button {
                    ItemFeedback.complete(item, context: context, toasts: toasts)
                } label: {
                    Label("Erledigt", systemImage: "checkmark")
                }
                .tint(.green)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                ItemFeedback.delete(item, context: context, toasts: toasts)
            } label: {
                Label("Löschen", systemImage: "trash")
            }
            Button {
                ItemFeedback.togglePin(item, context: context, toasts: toasts)
            } label: {
                Label(item.isPinned ? "Lösen" : "Anheften", systemImage: item.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
        .contextMenu {
            ItemContextMenu(item: item) { editingItem = item }
        }
    }

    private var filteredItems: [CountdownItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { item in
            switch kindFilter {
            case .all: break
            case .tasks: if item.kind != .task { return false }
            case .events: if item.kind != .event { return false }
            }
            if let categoryFilter, item.category?.id != categoryFilter { return false }
            guard !query.isEmpty else { return true }
            return item.title.localizedCaseInsensitiveContains(query)
                || item.notes.localizedCaseInsensitiveContains(query)
                || (item.category?.name.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(KindFilter.allCases) { filter in
                    FilterChip(title: filter.title, isSelected: kindFilter == filter) {
                        kindFilter = filter
                    }
                }
                if !categories.isEmpty {
                    Divider().frame(height: 20)
                    ForEach(categories) { category in
                        FilterChip(
                            title: category.name,
                            colorHex: category.colorHex,
                            isSelected: categoryFilter == category.id
                        ) {
                            categoryFilter = categoryFilter == category.id ? nil : category.id
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Noch keine Einträge", systemImage: "hourglass")
        } description: {
            Text("Lege Termine, Fristen und wiederkehrende Aufgaben an – oder übernimm sie aus deinem Kalender.")
        } actions: {
            Button {
                router.showingNewItem = true
            } label: {
                Label("Eintrag hinzufügen", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            Button {
                router.showingImport = true
            } label: {
                Label("Aus Kalender übernehmen", systemImage: "calendar.badge.plus")
            }
            Button("Beispiele laden") {
                SampleData.insert(into: context)
                toasts.show("Beispiele hinzugefügt – entfernen in den Einstellungen", systemImage: "sparkles")
            }
            .font(.footnote)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Toggle(isOn: $showCompleted) {
                    Label("Erledigte anzeigen", systemImage: "checkmark.circle")
                }
                Picker(selection: $styleRaw) {
                    Text("In Tagen").tag(CountdownStyle.days.rawValue)
                    Text("Jahre, Monate, Tage").tag(CountdownStyle.detailed.rawValue)
                } label: {
                    Label("Restzeit", systemImage: "hourglass")
                }
            } label: {
                Label("Ansicht", systemImage: "line.3.horizontal.decrease.circle")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button {
                    router.showingNewItem = true
                } label: {
                    Label("Neuer Eintrag", systemImage: "plus")
                }
                Button {
                    router.showingImport = true
                } label: {
                    Label("Aus Kalender übernehmen", systemImage: "calendar.badge.plus")
                }
            } label: {
                Label("Hinzufügen", systemImage: "plus")
            } primaryAction: {
                router.showingNewItem = true
            }
        }
    }
}

/// Kennzahlen oben in der Übersicht.
struct SummaryHeader: View {
    let items: [CountdownItem]
    let now: Date

    var body: some View {
        let counts = computeCounts()
        HStack(spacing: 10) {
            SummaryTile(value: counts.overdue, title: "Überfällig", systemImage: "exclamationmark.circle.fill", tint: .red)
            SummaryTile(value: counts.today, title: "Heute", systemImage: "sun.max.fill", tint: .orange)
            SummaryTile(value: counts.week, title: "7 Tage", systemImage: "calendar", tint: .brand)
        }
        .padding(.vertical, 4)
    }

    private func computeCounts() -> (overdue: Int, today: Int, week: Int) {
        let calendar = AppFormat.calendar
        var overdue = 0, today = 0, week = 0
        for item in items {
            let schedule = item.schedule
            switch schedule.state(now: now, calendar: calendar) {
            case .overdue: overdue += 1
            case .today: today += 1
            case .upcoming:
                if schedule.dayDelta(now: now, calendar: calendar) <= 7 { week += 1 }
            case .completed, .past: break
            }
        }
        return (overdue, today, week)
    }
}

struct SummaryTile: View {
    let value: Int
    let title: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.subheadline)
                .foregroundStyle(value > 0 ? tint : Color.secondary)
            Text("\(value)")
                .font(.title2.weight(.bold))
                .foregroundStyle(value > 0 ? Color.primary : Color.secondary)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
