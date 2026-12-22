import RestzeitCore
import SwiftData
import SwiftUI

enum KindFilter: String, CaseIterable, Identifiable {
    case all, tasks, events
    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return L("Aufgaben und Ereignisse", "Tasks and events")
        case .tasks: return L("Nur Aufgaben", "Tasks only")
        case .events: return L("Nur Ereignisse", "Events only")
        }
    }

    func matches(_ kind: ItemKind) -> Bool {
        switch self {
        case .all: return true
        case .tasks: return kind == .task
        case .events: return kind == .event
        }
    }
}

struct OverviewScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Environment(FreshItems.self) private var fresh

    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @AppStorage(SettingsKey.showCompleted, store: AppGroup.defaults) private var showCompleted = false
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue
    @AppStorage(SettingsKey.undatedExpanded, store: AppGroup.defaults) private var undatedExpanded = false
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspaceRaw = Workspace.personal.rawValue

    @State private var mode = OverviewMode(rawValue: AppSettings.defaults.string(forKey: SettingsKey.startMode) ?? "") ?? .time
    @State private var searchText = ""
    @State private var kindFilter: KindFilter = .all
    @State private var editingItem: CountdownItem?
    @State private var showPDFExport = false
    @State private var showNewList = false

    private var style: CountdownStyle { CountdownStyle(rawValue: styleRaw) ?? .days }
    private var workspace: Workspace { workspacesEnabled ? Workspace(rawValue: workspaceRaw) ?? .personal : .personal }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.overviewPath) {
            TimelineView(.everyMinute) { timeline in
                content(now: timeline.date)
            }
            .navigationTitle(workspacesEnabled ? workspace.title : AppInfo.name)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: L("Einträge durchsuchen", "Search entries")
            )
            .toolbar { toolbarContent }
            .navigationDestination(for: Route.self) { RouteDestination(route: $0) }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !items.isEmpty && searchText.isEmpty { QuickEntryBar() }
            }
        }
        .sheet(item: $editingItem) { ItemEditorView(item: $0) }
        .sheet(isPresented: $showNewList) { CategoryEditorView(category: nil) }
        .sheet(isPresented: $showPDFExport) { PDFExportSheet() }
        // Neu Angelegtes bleibt oben, bis sich die Ansicht ändert.
        .onChange(of: mode) { fresh.settle() }
        .onChange(of: workspaceRaw) { fresh.settle() }
        .onChange(of: kindFilter) { fresh.settle() }
    }

    // MARK: Inhalt

    @ViewBuilder
    private func content(now: Date) -> some View {
        if items.isEmpty {
            OverviewEmptyState()
        } else {
            let visible = visibleItems
            List {
                Group {
                    if searchText.isEmpty {
                        Section {
                            SegmentBar(OverviewMode.allCases.map { ($0, $0.title) }, selection: $mode)
                                .bareRow(top: 2, bottom: mode == .all ? 0 : 6)
                            if mode == .time {
                                SummaryBar(entries: visible.map(\.overviewEntry), now: now)
                                    .bareRow(top: 6)
                            }
                        }
                    }
                    if !searchText.isEmpty {
                        flatSection(visible, now: now, includesCompleted: true)
                    } else {
                        switch mode {
                        case .time: timeSections(visible, now: now)
                        case .lists: ListsSections(items: visible, categories: visibleCategories, now: now) { showNewList = true }
                        case .all: flatSection(visible, now: now, includesCompleted: showCompleted)
                        }
                    }
                }
                .themedRows()
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(12)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .themedList()
            .pullToSync()
            .animation(.default, value: fresh.ids)
            .animation(.default, value: undatedExpanded)
        }
    }

    @ViewBuilder
    private func timeSections(_ visible: [CountdownItem], now: Date) -> some View {
        let groups = OverviewPlanner.groups(
            visible.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: AppFormat.calendar, showCompleted: showCompleted
        )
        let byID = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        if groups.isEmpty { nothingFound }
        ForEach(groups) { group in
            Section {
                ForEach(group.visibleIDs(isExpanded: undatedExpanded).compactMap { byID[$0] }) { item in
                    EntryLink(item: item, now: now, style: style) { editingItem = $0 }
                }
                if group.isCollapsible { MoreRow(hidden: group.hiddenCount, isExpanded: $undatedExpanded) }
            } header: {
                SectionTitle(
                    title: group.kind.title,
                    detail: group.kind == .fresh ? nil : "\(group.ids.count)",
                    tint: group.kind == .fresh ? theme.accent : (group.kind == .overdue ? theme.over : nil)
                )
            }
        }
    }

    /// Aufgaben und Ereignisse gemeinsam in einer einzigen Liste.
    @ViewBuilder
    private func flatSection(_ visible: [CountdownItem], now: Date, includesCompleted: Bool) -> some View {
        let ids = OverviewPlanner.flat(
            visible.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: AppFormat.calendar, showCompleted: includesCompleted
        )
        let byID = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        if ids.isEmpty {
            nothingFound
        } else {
            Section {
                ForEach(ids.compactMap { byID[$0] }) { item in
                    EntryLink(item: item, now: now, style: style) { editingItem = $0 }
                }
            } header: {
                SectionTitle(title: AppText.entries(ids.count))
            }
        }
    }

    private var nothingFound: some View {
        Section {
            EmptyHint(
                title: searchText.isEmpty ? L("Hier steht nichts an", "Nothing here") : L("Keine Treffer", "No results"),
                systemImage: searchText.isEmpty ? "checkmark.circle" : "magnifyingglass",
                message: searchText.isEmpty
                    ? L("In dieser Ansicht gibt es keine Einträge.", "There are no entries in this view.")
                    : L("Für „\(searchText)“ gibt es keine Einträge.", "There are no entries for “\(searchText)”.")
            )
        }
    }

    private var visibleItems: [CountdownItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { item in
            guard kindFilter.matches(item.kind) else { return false }
            if workspacesEnabled && !workspace.contains(item.workspaceRaw) { return false }
            guard !query.isEmpty else { return true }
            let fields = [item.title, item.notes, item.location, item.contact, item.category?.name ?? "", item.checklistRaw]
            return fields.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    private var visibleCategories: [ItemCategory] {
        workspacesEnabled ? categories.filter { workspace.contains($0.spaceRaw) } : categories
    }

    // MARK: Leiste

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if workspacesEnabled {
            ToolbarItem(placement: .principal) {
                Picker(L("Bereich", "Space"), selection: $workspaceRaw) {
                    ForEach(Workspace.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
        } else {
            ToolbarItem(placement: .topBarLeading) { TodayLabel() }.withoutGlass()
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Section {
                    Button {
                        router.addItem()
                    } label: {
                        Label(L("Neuer Eintrag", "New entry"), systemImage: "plus")
                    }
                    Button {
                        showNewList = true
                    } label: {
                        Label(L("Neue Liste", "New list"), systemImage: "folder.badge.plus")
                    }
                    Button {
                        router.showingImport = true
                    } label: {
                        Label(L("Importieren", "Import"), systemImage: "square.and.arrow.down")
                    }
                }
                Section {
                    Picker(selection: $kindFilter) {
                        ForEach(KindFilter.allCases) { Text($0.title).tag($0) }
                    } label: {
                        Label(L("Anzeigen", "Show"), systemImage: "line.3.horizontal.decrease")
                    }
                    .pickerStyle(.menu)
                    Picker(selection: $styleRaw) {
                        Text(L("In Tagen", "In days")).tag(CountdownStyle.days.rawValue)
                        Text(L("Jahre, Monate, Tage", "Years, months, days")).tag(CountdownStyle.detailed.rawValue)
                    } label: {
                        Label(L("Zeitangabe", "Time format"), systemImage: "clock")
                    }
                    .pickerStyle(.menu)
                    Toggle(isOn: $showCompleted) {
                        Label(L("Erledigte anzeigen", "Show completed"), systemImage: "checkmark.circle")
                    }
                }
                Section {
                    Button {
                        showPDFExport = true
                    } label: {
                        Label(L("Als PDF exportieren", "Export as PDF"), systemImage: "doc.richtext")
                    }
                }
            } label: {
                Label(L("Mehr", "More"), systemImage: "ellipsis.circle")
            }
        }
    }
}

/// Ziel einer Navigation, gemeinsam für Übersicht und Kalender.
struct RouteDestination: View {
    let route: Route

    var body: some View {
        switch route {
        case .item(let id): ItemDetailLoader(itemID: id)
        case .list(let scope): ListScreen(scope: scope)
        }
    }
}

/// Letzte Zeile eines zugeklappten Abschnitts.
struct MoreRow: View {
    @Environment(\.theme) private var theme
    let hidden: Int
    @Binding var isExpanded: Bool

    var body: some View {
        Button {
            isExpanded.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 24)
                Text(isExpanded ? L("Weniger anzeigen", "Show less") : L("\(hidden) weitere anzeigen", "Show \(hidden) more"))
                    .font(.subheadline.weight(.medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(theme.accent)
            .frame(minHeight: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 2, leading: 14, bottom: 2, trailing: 14))
        .alignmentGuide(.listRowSeparatorLeading) { _ in 36 }
    }
}

/// Kennzahlen als ruhiger Block in der Themenfarbe.
struct SummaryBar: View {
    @Environment(\.theme) private var theme
    let entries: [OverviewEntry]
    let now: Date

    var body: some View {
        let counts = OverviewPlanner.counts(entries, now: now, calendar: AppFormat.calendar)
        HStack(spacing: 0) {
            cell(counts.overdue, L("Überfällig", "Overdue"), isAlert: counts.overdue > 0)
            divider
            cell(counts.today, L("Heute", "Today"))
            divider
            cell(counts.week, L("In 7 Tagen", "Next 7 days"))
        }
        .padding(.vertical, 13)
        .background(theme.main, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
    }

    private var divider: some View {
        Rectangle().fill(theme.main2).frame(width: 1, height: 44)
    }

    private func cell(_ value: Int, _ title: String, isAlert: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("\(value)")
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(isAlert ? theme.signal : theme.onMain)
                .contentTransition(.numericText())
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(theme.onMain.opacity(0.88))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Schreibfeld am unteren Rand: tippen, einsprechen oder ausführlich anlegen.
struct QuickEntryBar: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    var categoryID: UUID?

    var body: some View {
        HStack(spacing: 2) {
            Button {
                router.quickEntry = QuickEntryRequest(categoryID: categoryID)
            } label: {
                Text(L("Neuer Eintrag", "New entry"))
                    .foregroundStyle(theme.ink2)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            Button {
                router.quickEntry = QuickEntryRequest(startsDictation: true, categoryID: categoryID)
            } label: {
                Image(systemName: "mic")
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.accent)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(L("Eintrag einsprechen", "Dictate an entry"))
            Button {
                router.addItem(category: categoryID)
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.bold))
                    .foregroundStyle(theme.onAccent)
                    .frame(width: 40, height: 40)
                    .background(theme.accent, in: RoundedRectangle(cornerRadius: theme.controlRadius, style: .continuous))
            }
            .accessibilityLabel(L("Eintrag mit allen Angaben anlegen", "Create an entry with all details"))
        }
        .buttonStyle(.plain)
        .padding(.leading, 16)
        .padding(.trailing, 5)
        .padding(.vertical, 3)
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.controlRadius + 4, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: theme.controlRadius + 4, style: .continuous).strokeBorder(theme.line, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background {
            // Weicher Auslauf, damit Zeilen nicht hart hinter dem Feld verschwinden.
            LinearGradient(colors: [theme.page.opacity(0), theme.page], startPoint: .top, endPoint: .center)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
    }
}

/// Erster Start ohne Einträge.
private struct OverviewEmptyState: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Environment(MirrorService.self) private var mirror

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                LogoView(size: 104)
                    .padding(.top, 48)
                VStack(spacing: 6) {
                    Text(L("Noch nichts eingetragen", "Nothing here yet"))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(theme.ink)
                    Text(L("Leg Aufgaben, Fristen und Termine an oder verbinde deinen Kalender.",
                           "Add tasks, deadlines and events, or connect your calendar."))
                        .foregroundStyle(theme.ink2)
                        .multilineTextAlignment(.center)
                }
                VStack(spacing: 10) {
                    Button(L("Eintrag anlegen", "Create an entry")) { router.quickEntry = QuickEntryRequest() }
                        .buttonStyle(MainButtonStyle())
                    if !mirror.isConfigured {
                        Button {
                            router.showingConnectOffer = true
                        } label: {
                            Text(L("Kalender und Erinnerungen verbinden", "Connect Calendar and Reminders"))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                    Button {
                        SampleData.insert(into: context)
                        toasts.show(L("Beispiele hinzugefügt. Entfernen geht in den Einstellungen.",
                                      "Examples added. You can remove them in Settings."), systemImage: "sparkles")
                    } label: {
                        Text(L("Mit Beispielen ausprobieren", "Try it with examples"))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .font(.body.weight(.medium))
                .tint(theme.accent)
                .padding(.top, 8)
            }
            .padding(.horizontal, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.page.ignoresSafeArea())
    }
}
