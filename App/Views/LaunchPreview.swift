import RestzeitCore
import SwiftUI

/// Erstes Bild nach dem Antippen des App-Symbols: der Stand aus dem Widget-Schnappschuss.
///
/// Gleicht der Übersicht Stück für Stück und wird nach dem Öffnen der Datenbank von ihr ersetzt.
/// Wer dort oben oder unten etwas ändert, ändert es bitte auch hier, sonst springt das Bild beim Start.
struct LaunchPreview: View {
    private let theme: AppTheme
    private let entries: [OverviewEntry]
    private let groups: [OverviewGroup]
    private let items: [UUID: WidgetItem]
    private let lists: [UUID: String]
    private let now = Date.now
    private let isFiltered: Bool

    init() {
        // Privat und Arbeit unterscheiden sich nur in den Farben.
        theme = AppSettings.workspace == .work ? .theme(.arbeit) : .selected
        let mode = OverviewMode(rawValue: AppSettings.defaults.string(forKey: SettingsKey.startMode) ?? "") ?? .all
        // Nur die Standardansicht vorwegnehmen; für die anderen Aufbauten fehlen im Schnappschuss Angaben.
        let showsList = mode == .all && !AppSettings.workspacesEnabled && !AppSettings.hannahActive
        let snapshot = showsList ? SharedStore.loadSnapshot() : .empty
        let showsEvents = AppSettings.eventsInOverview
        let visible = snapshot.visibleItems.filter { showsEvents || $0.schedule.kind == .task }
        isFiltered = !showsEvents || !AppSettings.hiddenLists.isEmpty
        items = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        lists = Dictionary(snapshot.categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        entries = visible.map(\.overviewEntry)
        groups = OverviewPlanner.groups(entries, now: now, calendar: AppFormat.calendar, showCompleted: false)
    }

    var body: some View {
        content
            .environment(\.theme, theme)
            .environment(\.locale, AppFormat.locale)
            .tint(theme.accent)
            .preferredColorScheme(AppearanceChoice(rawValue: AppSettings.defaults.string(forKey: SettingsKey.appearance) ?? "")?.colorScheme)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var content: some View {
        if AppSettings.hannahActive {
            theme.page.ignoresSafeArea()
        } else {
            TabView(selection: .constant(TabID.overview)) {
                Tab(L("Übersicht", "Overview"), systemImage: "checklist", value: TabID.overview) { overview }
                Tab(L("Kalender", "Calendar"), systemImage: "calendar", value: TabID.calendar) { theme.page }
                Tab(L("Statistik", "Statistics"), systemImage: "chart.bar.xaxis", value: TabID.statistics) { theme.page }
                Tab(L("Einstellungen", "Settings"), systemImage: "gearshape", value: TabID.settings) { theme.page }
            }
        }
    }

    private var overview: some View {
        NavigationStack {
            List {
                Group {
                    if !groups.isEmpty {
                        Section {
                            SummaryBar(entries: entries, now: now)
                                .mainRow(theme, insets: SummaryBar.insets)
                        } header: {
                            SegmentBar(OverviewMode.allCases.map { ($0, $0.title) }, selection: .constant(.all))
                                .bareHeader(top: 2, bottom: 12)
                        }
                    }
                    ForEach(groups.prefix(4)) { group in
                        Section {
                            ForEach(group.visibleIDs(isExpanded: false).prefix(8).compactMap { items[$0] }) { row($0) }
                            if group.isCollapsible { MoreRow(hidden: group.hiddenCount, isExpanded: .constant(false)) }
                        } header: {
                            SectionTitle(title: group.kind.title, detail: "\(group.ids.count)", tint: group.kind == .overdue ? theme.over : nil)
                        }
                    }
                }
                .themedRows()
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(12)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .themedList()
            .navigationTitle(AppSettings.workspacesEnabled ? AppSettings.workspace.title : AppInfo.name)
            .searchable(
                text: .constant(""),
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: L("Einträge durchsuchen", "Search entries")
            )
            .toolbar {
                if !AppSettings.workspacesEnabled {
                    ToolbarItem(placement: .topBarLeading) { TodayLabel() }.withoutGlass()
                }
                ToolbarItem(placement: .topBarTrailing) { FilterButton(isActive: isFiltered) {} }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {} label: {
                        Label(L("Mehr", "More"), systemImage: "ellipsis.circle")
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !groups.isEmpty { QuickEntryBar() }
            }
        }
    }

    private func row(_ item: WidgetItem) -> some View {
        HStack(spacing: 12) {
            if item.schedule.kind == .task {
                Circle()
                    .strokeBorder(Color.list(item.colorHex), lineWidth: 1.75)
                    .frame(width: 24, height: 24)
                    .frame(minHeight: 40)
            } else {
                ItemIcon(symbol: item.symbolName, colorHex: item.colorHex, size: 24)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                let meta = meta(item)
                if !meta.isEmpty {
                    HStack(spacing: 5) {
                        if item.schedule.kind == .task {
                            Image(systemName: item.symbolName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Color.list(item.colorHex))
                        }
                        Text(meta).lineLimit(1)
                    }
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            RestValue(schedule: item.schedule, now: now)
        }
        .padding(.vertical, 5)
        .frame(minHeight: 44)
        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
        .alignmentGuide(.listRowSeparatorLeading) { _ in 36 }
    }

    private func meta(_ item: WidgetItem) -> String {
        var parts: [String] = []
        if item.schedule.hasDueDate {
            let due = item.schedule.effectiveDueDate(now: now, calendar: AppFormat.calendar)
            parts.append(AppFormat.listDate(due, isAllDay: item.schedule.isAllDay, now: now))
        }
        if item.schedule.rule.isRepeating { parts.append(AppText.ruleDescription(item.schedule.rule)) }
        if let id = item.categoryID, let name = lists[id], !name.isEmpty { parts.append(name) }
        return parts.joined(separator: " · ")
    }
}
