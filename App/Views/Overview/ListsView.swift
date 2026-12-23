import RestzeitCore
import SwiftData
import SwiftUI

/// Ansicht „Listen“: Kacheln für schnelle Fragen, darunter die eigenen Listen – wie in der Erinnerungen-App.
struct ListsSections: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    let items: [CountdownItem]
    let categories: [ItemCategory]
    let now: Date
    let onNewList: () -> Void

    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @State private var editingCategory: ItemCategory?

    var body: some View {
        let entries = items.map(\.overviewEntry)
        let counts = OverviewPlanner.counts(entries, now: now, calendar: AppFormat.calendar)
        Section {
        } header: {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    ScopeTile(scope: .today, value: counts.today, isHighlighted: true)
                    ScopeTile(scope: .overdue, value: counts.overdue)
                }
                HStack(spacing: 10) {
                    ScopeTile(scope: .unscheduled, value: counts.unscheduled)
                    ScopeTile(scope: .all, value: counts.active)
                }
            }
            .bareHeader()
        }
        Section {
            let active = activeCounts
            ForEach(categories) { category in
                ListLink(category: category, count: active[category.id] ?? 0, link: mirror.link(forCategory: category.id))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button {
                            hide(category)
                        } label: {
                            Label(L("Ausblenden", "Hide"), systemImage: "eye.slash")
                        }
                        .tint(theme.ink2)
                        Button {
                            editingCategory = category
                        } label: {
                            Label(L("Bearbeiten", "Edit"), systemImage: "pencil")
                        }
                        .tint(theme.main)
                    }
                    .contextMenu {
                        Button {
                            editingCategory = category
                        } label: {
                            Label(L("Liste bearbeiten", "Edit list"), systemImage: "pencil")
                        }
                        Button {
                            hide(category)
                        } label: {
                            Label(L("Ausblenden", "Hide"), systemImage: "eye.slash")
                        }
                    }
            }
            .onMove(perform: move)
            Button(action: onNewList) {
                Label(L("Neue Liste", "New list"), systemImage: "plus")
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.accent)
            }
        } header: {
            SectionTitle(title: L("Meine Listen", "My lists"))
        }
        .sheet(item: $editingCategory) { CategoryEditorView(category: $0) }
    }

    private func hide(_ category: ItemCategory) {
        var hidden = HiddenLists(raw: hiddenRaw)
        hidden.set(category.id, hidden: true)
        withAnimation { hiddenRaw = hidden.raw }
        DataCoordinator.shared.dataChanged()
    }

    private var activeCounts: [UUID: Int] {
        let calendar = AppFormat.calendar
        var result: [UUID: Int] = [:]
        for item in items {
            guard let id = item.category?.id, item.schedule.isActive(now: now, calendar: calendar) else { continue }
            result[id, default: 0] += 1
        }
        return result
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = categories
        ordered.move(fromOffsets: source, toOffset: destination)
        // Nur die sichtbaren Listen tauschen untereinander ihre Plätze.
        let slots = categories.map(\.sortOrder).sorted()
        for (category, slot) in zip(ordered, slots) where category.sortOrder != slot { category.sortOrder = slot }
        ItemActions.save(context)
    }
}

extension ListScope {
    var title: String {
        switch self {
        case .today: return L("Heute", "Today")
        case .overdue: return L("Überfällig", "Overdue")
        case .scheduled: return L("Geplant", "Scheduled")
        case .unscheduled: return AppText.noDate
        case .all: return L("Alle Listen", "All lists")
        case .completed: return L("Erledigt", "Completed")
        case .category: return L("Liste", "List")
        }
    }

    var systemImage: String {
        switch self {
        case .today: return "sun.max"
        case .overdue: return "exclamationmark.circle"
        case .scheduled: return "calendar"
        case .unscheduled: return "tray"
        case .all: return "list.bullet"
        case .completed: return "checkmark.circle"
        case .category: return "folder"
        }
    }

    func contains(_ item: CountdownItem, now: Date) -> Bool {
        let state = item.schedule.state(now: now, calendar: AppFormat.calendar)
        switch self {
        case .today: return state == .today
        case .overdue: return state == .overdue
        case .scheduled: return state == .today || state == .upcoming || state == .overdue
        case .unscheduled: return state == .unscheduled
        case .all: return true
        case .completed: return state == .completed
        case .category(let id): return item.category?.id == id
        }
    }
}

private struct ScopeTile: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    let scope: ListScope
    let value: Int
    var isHighlighted = false

    var body: some View {
        // Schaltfläche statt NavigationLink: Der Weg führt über den Router, wie bei Widgets und Mitteilungen.
        Button {
            router.overviewPath.append(.list(scope))
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: scope.systemImage)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(symbolColor)
                    Spacer()
                    Text("\(value)")
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(isHighlighted ? theme.onMain : theme.ink)
                        .contentTransition(.numericText())
                }
                Text(scope.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isHighlighted ? theme.onMain : theme.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .background(isHighlighted ? theme.main : theme.card, in: RoundedRectangle(cornerRadius: theme.listRadius, style: .continuous))
        .accessibilityLabel("\(scope.title), \(AppText.entries(value))")
    }

    private var symbolColor: Color {
        if isHighlighted { return theme.signal }
        return scope == .overdue && value > 0 ? theme.over : theme.accent
    }
}

private struct ListLink: View {
    @Environment(\.theme) private var theme
    let category: ItemCategory
    let count: Int
    let link: MirrorLink?

    var body: some View {
        NavigationLink(value: Route.list(.category(category.id))) {
            HStack(spacing: 12) {
                ItemIcon(symbol: category.symbolName, colorHex: category.colorHex, size: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(category.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.ink)
                    if let link {
                        Label(link.kind == .reminder ? L("Erinnerungen", "Reminders") : L("Kalender", "Calendar"),
                              systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption)
                            .foregroundStyle(theme.ink2)
                    }
                }
                Spacer(minLength: 8)
                Text("\(count)")
                    .font(.body)
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
            }
        }
        .listRowInsets(EdgeInsets(top: 9, leading: 14, bottom: 9, trailing: 14))
        .accessibilityElement(children: .combine)
    }
}

/// Inhalt einer Liste oder Kachel.
struct ListScreen: View {
    let scope: ListScope

    @Environment(\.theme) private var theme
    @Environment(FreshItems.self) private var fresh
    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @AppStorage(SettingsKey.showCompleted, store: AppGroup.defaults) private var showCompleted = false
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue

    @State private var editingItem: CountdownItem?
    @State private var editingCategory: ItemCategory?
    @State private var showPDFExport = false
    /// „Alle Listen“: Diese Listen zeigen alles, die übrigen nur ihre nächsten Einträge.
    @State private var expandedLists: Set<String> = []

    private var category: ItemCategory? {
        guard case .category(let id) = scope else { return nil }
        return categories.first { $0.id == id }
    }

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            content(now: timeline.date)
        }
        .navigationTitle(category?.name ?? scope.title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let category {
                        Button {
                            editingCategory = category
                        } label: {
                            Label(L("Liste bearbeiten", "Edit list"), systemImage: "pencil")
                        }
                    }
                    if scope != .completed {
                        Toggle(isOn: $showCompleted) {
                            Label(L("Erledigte anzeigen", "Show completed"), systemImage: "checkmark.circle")
                        }
                    }
                    Button {
                        showPDFExport = true
                    } label: {
                        Label(L("Als PDF exportieren", "Export as PDF"), systemImage: "doc.richtext")
                    }
                } label: {
                    Label(L("Mehr", "More"), systemImage: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if scope != .completed { QuickEntryBar(categoryID: category?.id) }
        }
        .sheet(item: $editingItem) { ItemEditorView(item: $0) }
        .sheet(item: $editingCategory) { CategoryEditorView(category: $0) }
        .sheet(isPresented: $showPDFExport) { PDFExportSheet(scope: scope) }
        .onDisappear { fresh.settle() }
    }

    private func content(now: Date) -> some View {
        let hidden = AppSettings.hiddenLists, showsEvents = AppSettings.eventsInOverview
        let visible = items.filter { item in
            // Eine einzelne Liste zeigt immer alles, die Kacheln nur, was auch die Übersicht zeigt.
            if category == nil {
                guard !AppSettings.workspacesEnabled || AppSettings.workspace.contains(item.workspaceRaw) else { return false }
                // Frisch Angelegtes ist auch dann zu sehen, wenn es (noch) nicht zur Kachel passt.
                if fresh.ids.contains(item.id) { return true }
                guard showsEvents || item.kind == .task, !hidden.hides(item) else { return false }
            }
            return scope.contains(item, now: now)
        }
        return List {
            Group {
                if scope == .all {
                    listSections(visible, now: now)
                } else {
                    timeSections(visible, now: now)
                }
            }
            .themedRows()
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(12)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .themedList()
        .animation(.default, value: fresh.ids)
        .animation(.default, value: expandedLists)
    }

    private var style: CountdownStyle { CountdownStyle(rawValue: styleRaw) ?? .days }

    private var nothingOpen: some View {
        Section {
            EmptyHint(title: L("Nichts offen", "Nothing open"), systemImage: "checkmark.circle",
                      message: category == nil ? nil : L("In dieser Liste ist alles erledigt.", "Everything in this list is done."))
        }
    }

    @ViewBuilder
    private func timeSections(_ visible: [CountdownItem], now: Date) -> some View {
        let groups = OverviewPlanner.groups(
            visible.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: AppFormat.calendar,
            showCompleted: showCompleted || scope == .completed
        )
        let byID = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        if groups.isEmpty { nothingOpen }
        ForEach(groups) { group in
            Section {
                ForEach(group.ids.compactMap { byID[$0] }) { item in
                    EntryLink(item: item, now: now, style: style) { editingItem = $0 }
                }
            } header: {
                SectionTitle(title: group.kind.title, detail: "\(group.ids.count)",
                             tint: group.kind == .fresh ? theme.accent : (group.kind == .overdue ? theme.over : nil))
            }
        }
    }

    private struct ListBlock: Identifiable {
        let id: String
        let title: String
        let items: [CountdownItem]
    }

    /// „Alle Listen“: eine nach der anderen auf einer Seite, in der eigenen Reihenfolge.
    @ViewBuilder
    private func listSections(_ visible: [CountdownItem], now: Date) -> some View {
        let blocks = blocks(visible, now: now)
        if blocks.isEmpty { nothingOpen }
        ForEach(blocks) { block in
            let hidden = ListFold.long.hiddenCount(of: block.items.count)
            let isExpanded = expandedLists.contains(block.id)
            Section {
                ForEach(isExpanded ? block.items : ListFold.long.visible(of: block.items)) { item in
                    EntryLink(item: item, now: now, style: style) { editingItem = $0 }
                }
                if hidden > 0 {
                    MoreRow(hidden: hidden, isExpanded: Binding(
                        get: { expandedLists.contains(block.id) },
                        set: { if $0 { expandedLists.insert(block.id) } else { expandedLists.remove(block.id) } }
                    ))
                }
            } header: {
                SectionTitle(title: block.title, detail: "\(block.items.count)")
            }
        }
    }

    private func blocks(_ visible: [CountdownItem], now: Date) -> [ListBlock] {
        let byList = Dictionary(grouping: visible) { $0.category?.id }
        func block(_ id: UUID?, _ title: String) -> ListBlock? {
            guard let members = byList[id] else { return nil }
            let byID = Dictionary(members.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            let ids = OverviewPlanner.flat(
                members.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: AppFormat.calendar, showCompleted: showCompleted
            )
            return ids.isEmpty ? nil : ListBlock(id: id?.uuidString ?? "ohne", title: title, items: ids.compactMap { byID[$0] })
        }
        return (categories.map { block($0.id, $0.name) } + [block(nil, L("Ohne Liste", "No list"))]).compactMap { $0 }
    }
}
