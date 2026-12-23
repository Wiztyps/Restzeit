import RestzeitCore
import SwiftData
import SwiftUI

struct OverviewScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Environment(FreshItems.self) private var fresh
    @Environment(MirrorService.self) private var mirror

    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @AppStorage(SettingsKey.showCompleted, store: AppGroup.defaults) private var showCompleted = false
    @AppStorage(SettingsKey.countdownStyle, store: AppGroup.defaults) private var styleRaw = CountdownStyle.days.rawValue
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.eventsInOverview, store: AppGroup.defaults) private var eventsInOverview = true
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspaceRaw = Workspace.personal.rawValue

    /// Beginnt immer mit der Startansicht aus den Einstellungen.
    @State private var mode = OverviewMode(rawValue: AppSettings.defaults.string(forKey: SettingsKey.startMode) ?? "") ?? .all
    @State private var expanded: Set<OverviewSectionKind> = []
    @State private var searchText = ""
    @State private var editingItem: CountdownItem?
    @State private var showPDFExport = false
    @State private var showNewList = false
    @State private var showFilter = false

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
        .sheet(isPresented: $showFilter) { ListSettingsSheet() }
        // Neu Angelegtes bleibt oben, bis sich die Ansicht ändert (siehe auch `modeSelection`).
        .onChange(of: workspaceRaw) { fresh.settle() }
        .onChange(of: eventsInOverview) { fresh.settle() }
        .onChange(of: hiddenRaw) { fresh.settle() }
    }

    /// Neu Angelegtes reiht sich im selben Schritt ein, sonst stünde es nach dem Wechsel erst noch kurz oben.
    private var modeSelection: Binding<OverviewMode> {
        Binding(
            get: { MainActor.assumeIsolated { mode } },
            set: { newMode in
                MainActor.assumeIsolated {
                    fresh.settle()
                    mode = newMode
                }
            }
        )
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
                        // In beiden Ansichten dasselbe: Beim Wechsel tauscht sich nur aus, was darunter steht.
                        Section {
                            SummaryBar(entries: visible.map(\.overviewEntry), now: now)
                                .mainRow(theme)
                        } header: {
                            SegmentBar(OverviewMode.allCases.map { ($0, $0.title) }, selection: modeSelection)
                                .bareHeader(top: 2, bottom: 12)
                        }
                    }
                    if !searchText.isEmpty {
                        searchResults(visible, now: now)
                    } else {
                        switch mode {
                        case .all: timeSections(visible, now: now)
                        case .lists: ListsSections(items: visible, categories: listedCategories(visible), now: now) { showNewList = true }
                        }
                        if isFiltered { FilterHint(hiddenLists: hiddenListCount, showsEvents: eventsInOverview) { showFilter = true } }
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
            .animation(.default, value: expanded)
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
                ForEach(group.visibleIDs(isExpanded: expanded.contains(group.kind)).compactMap { byID[$0] }) { item in
                    EntryLink(item: item, now: now, style: style) { editingItem = $0 }
                }
                if group.isCollapsible { MoreRow(hidden: group.hiddenCount, isExpanded: isExpanded(group.kind)) }
            } header: {
                SectionTitle(
                    title: group.kind.title,
                    detail: group.kind == .fresh ? nil : "\(group.ids.count)",
                    tint: group.kind == .fresh ? theme.accent : (group.kind == .overdue ? theme.over : nil)
                )
            }
        }
    }

    private func isExpanded(_ kind: OverviewSectionKind) -> Binding<Bool> {
        Binding(
            get: { expanded.contains(kind) },
            set: { if $0 { expanded.insert(kind) } else { expanded.remove(kind) } }
        )
    }

    /// Treffer ohne Abschnitte in einer einzigen Liste, auch schon Erledigtes.
    @ViewBuilder
    private func searchResults(_ visible: [CountdownItem], now: Date) -> some View {
        let ids = OverviewPlanner.flat(
            visible.map(\.overviewEntry), fresh: fresh.ids, now: now, calendar: AppFormat.calendar, showCompleted: true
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
        let hidden = HiddenLists(raw: hiddenRaw)
        return items.filter { item in
            if workspacesEnabled && !workspace.contains(item.workspaceRaw) { return false }
            guard !query.isEmpty else {
                // Gerade Angelegtes ist auch dann kurz zu sehen, wenn seine Liste ausgeblendet ist.
                return ((eventsInOverview || item.kind == .task) && !hidden.hides(item)) || fresh.ids.contains(item.id)
            }
            // Die Suche findet auch Ausgeblendetes.
            let fields = [item.title, item.notes, item.location, item.contact, item.category?.name ?? "", item.checklistRaw]
            return fields.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    private func listedCategories(_ visible: [CountdownItem]) -> [ItemCategory] {
        let hidden = HiddenLists(raw: hiddenRaw)
        // Stehen Ereignisse nur im Kalender, wären dessen Listen hier leer.
        let used = eventsInOverview ? [] : Set(visible.compactMap { $0.category?.id })
        return categories.filter { category in
            guard !hidden.contains(category.id), !workspacesEnabled || workspace.contains(category.spaceRaw) else { return false }
            return eventsInOverview || used.contains(category.id) || mirror.link(forCategory: category.id)?.kind != .event
        }
    }

    private var hiddenListCount: Int {
        let hidden = HiddenLists(raw: hiddenRaw)
        guard !hidden.isEmpty else { return 0 }
        return categories.filter { hidden.contains($0.id) && (!workspacesEnabled || workspace.contains($0.spaceRaw)) }.count
            + (hidden.contains(nil) ? 1 : 0)
    }

    private var isFiltered: Bool { !eventsInOverview || hiddenListCount > 0 }

    // MARK: Leiste

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if workspacesEnabled {
            ToolbarItem(placement: .principal) {
                Picker(L("Bereich", "Space"), selection: $workspaceRaw) {
                    ForEach(Workspace.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .frame(width: 176)
            }
        } else {
            ToolbarItem(placement: .topBarLeading) { TodayLabel() }.withoutGlass()
        }
        ToolbarItem(placement: .topBarTrailing) {
            FilterButton(isActive: isFiltered) { showFilter = true }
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
                }
                Section {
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
    let hidden: Int
    @Binding var isExpanded: Bool

    var body: some View {
        ActionRow(title: isExpanded ? L("Weniger anzeigen", "Show less") : L("\(hidden) weitere anzeigen", "Show \(hidden) more"),
                  symbol: isExpanded ? "chevron.up" : "chevron.down") { isExpanded.toggle() }
    }
}

/// Letzte Zeile einer Karte, die etwas auslöst: „5 weitere anzeigen“, „Neue Liste“.
struct ActionRow: View {
    @Environment(\.theme) private var theme
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.footnote.weight(.semibold))
                    .frame(width: 24)
                Text(title)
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

/// Kennzahlen als ruhiger Block in der Themenfarbe, unter „Alles“ und „Listen“ derselbe. Antippen zeigt, was dahintersteht.
/// Gehört in eine `mainRow`, die Karte zeichnet iOS.
struct SummaryBar: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    let entries: [OverviewEntry]
    let now: Date

    var body: some View {
        let counts = OverviewPlanner.counts(entries, now: now, calendar: AppFormat.calendar)
        HStack(spacing: 0) {
            cell(.overdue, L("Überfällig", "Overdue"), counts.overdue, isAlert: counts.overdue > 0)
            divider
            cell(.today, L("Heute", "Today"), counts.today)
            divider
            cell(.week, L("In 7 Tagen", "Next 7 days"), counts.week)
        }
    }

    private var divider: some View {
        Rectangle().fill(theme.main2).frame(width: 1, height: 44)
    }

    private func cell(_ scope: ListScope, _ title: String, _ value: Int, isAlert: Bool = false) -> some View {
        // Schaltfläche statt NavigationLink: Der Weg führt über den Router, wie bei Widgets und Mitteilungen.
        Button {
            router.overviewPath.append(.list(scope))
        } label: {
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
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(AppText.entries(value))")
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
