import RestzeitCore
import SwiftData
import SwiftUI

/// Was in der App zu sehen ist: Aufgaben, Ereignisse und jede Liste einzeln. Verbundene Kalender sind hier auch Listen.
///
/// Die Auswahl gilt für Übersicht und Kalender gemeinsam und bleibt gespeichert. Ausgeblendetes verschwindet
/// nur aus dem Blick: Es wird weiter abgeglichen, erinnert wie bisher und lässt sich suchen.
struct ListFilterView: View {
    /// Aufgaben oder Ereignisse: betrifft nur die Übersicht. Der Kalender hat dafür seine eigenen Ansichten.
    var showsKinds = true
    /// Führt zu „Kalender und Erinnerungen“, wo sich ein Kalender ganz abschalten lässt.
    var onManage: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    @Environment(CalendarImportService.self) private var access
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @Query private var items: [CountdownItem]
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.hiddenCalendars, store: AppGroup.defaults) private var hiddenCalendarsRaw = ""
    @AppStorage(SettingsKey.kindFilter, store: AppGroup.defaults) private var kind = KindFilter.all

    var body: some View {
        let counts = activeCounts
        let groups = groups(counts)
        return Form {
            Group {
                if showsKinds {
                    Section {
                        SegmentBar(KindFilter.allCases.map { ($0, $0.shortTitle) }, selection: $kind)
                            .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10))
                    } header: {
                        SectionTitle(title: L("In der Übersicht", "In the overview"))
                    }
                }
                ForEach(groups) { group in
                    Section {
                        ForEach(group.lists) { list in
                            Toggle(isOn: visibility(of: list)) { row(list) }
                        }
                    } header: {
                        header(group)
                    } footer: {
                        if group.id == groups.last?.id {
                            Text(L("Gilt für Übersicht und Kalender, dazu für Widgets und die Zahl am App-Symbol. Die Suche findet weiterhin alles.",
                                   "Applies to the overview and the calendar as well as widgets and the badge on the app icon. Search still finds everything."))
                        }
                    }
                }
                if let onManage, mirror.isConfigured {
                    Section {
                        Button(action: onManage) {
                            SettingsLabel(L("Kalender und Erinnerungen", "Calendar and Reminders"), symbol: "arrow.triangle.2.circlepath",
                                          detail: L("Einzelne Kalender ganz abschalten", "Turn individual calendars off completely"))
                        }
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Ein- und ausblenden", "Show and hide"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: hiddenRaw) { DataCoordinator.shared.dataChanged() }
    }

    // MARK: Listen

    private struct ListRow: Identifiable {
        /// `nil` = „Ohne Liste“.
        var categoryID: UUID?
        /// Nur bei Kalendern, die ohne eigene Liste angezeigt werden.
        var calendarID: String?
        let title: String
        let symbol: String
        let colorHex: String
        var count = 0
        var id: String { calendarID ?? categoryID?.uuidString ?? "ohne" }
    }

    private struct ListGroup: Identifiable {
        let id: String
        let lists: [ListRow]
    }

    private func groups(_ counts: [UUID?: Int]) -> [ListGroup] {
        var calendars: [ListRow] = [], reminders: [ListRow] = [], own: [ListRow] = []
        for category in categories {
            let row = ListRow(categoryID: category.id, title: category.name, symbol: category.symbolName, colorHex: category.colorHex, count: counts[category.id] ?? 0)
            switch mirror.link(forCategory: category.id)?.kind {
            case .event: calendars.append(row)
            case .reminder: reminders.append(row)
            case nil: own.append(row)
            }
        }
        calendars += shownOnly
        if let loose = counts[UUID?.none] {
            own.append(ListRow(categoryID: nil, title: L("Ohne Liste", "No list"), symbol: "tray", colorHex: ColorPalette.brandHex, count: loose))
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
            ItemIcon(symbol: list.symbol, colorHex: list.colorHex, size: 28)
            Text(list.title)
                .foregroundStyle(theme.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            if list.calendarID == nil {
                Text("\(list.count)")
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
            } else {
                Text(L("nur im Kalender", "calendar only"))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(list.title), \(list.calendarID == nil ? AppText.entries(list.count) : L("nur im Kalender", "calendar only"))")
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

    private func isHidden(_ list: ListRow) -> Bool {
        if let id = list.calendarID { return HiddenLists(raw: hiddenCalendarsRaw).contains(calendar: id) }
        return HiddenLists(raw: hiddenRaw).contains(list.categoryID)
    }

    private func visibility(of list: ListRow) -> Binding<Bool> {
        let raw = list.calendarID == nil ? $hiddenRaw : $hiddenCalendarsRaw
        return Binding(
            get: {
                let hidden = HiddenLists(raw: raw.wrappedValue)
                return !(list.calendarID.map(hidden.contains(calendar:)) ?? hidden.contains(list.categoryID))
            },
            set: { isVisible in
                var hidden = HiddenLists(raw: raw.wrappedValue)
                if let id = list.calendarID { hidden.set(calendar: id, hidden: !isVisible) } else { hidden.set(list.categoryID, hidden: !isVisible) }
                raw.wrappedValue = hidden.raw
            }
        )
    }

    private func set(_ lists: [ListRow], hidden isHidden: Bool) {
        var hidden = HiddenLists(raw: hiddenRaw), calendars = HiddenLists(raw: hiddenCalendarsRaw)
        for list in lists {
            if let id = list.calendarID { calendars.set(calendar: id, hidden: isHidden) } else { hidden.set(list.categoryID, hidden: isHidden) }
        }
        hiddenRaw = hidden.raw
        hiddenCalendarsRaw = calendars.raw
    }
}

/// Dieselbe Auswahl als Blatt, aus Übersicht oder Kalender heraus geöffnet.
struct ListFilterSheet: View {
    var showsKinds = true
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    var body: some View {
        NavigationStack {
            ListFilterView(showsKinds: showsKinds) {
                dismiss()
                router.openSettings(.sync)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Knopf in der Leiste. Gefüllt heißt: Es ist gerade nicht alles zu sehen.
struct FilterButton: View {
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(L("Ein- und ausblenden", "Show and hide"),
                  systemImage: isActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityValue(isActive ? L("Nicht alles zu sehen", "Not everything is shown") : "")
    }
}

/// Steht am Ende von Übersicht und Kalender, solange etwas ausgeblendet ist.
struct FilterHint: View {
    @Environment(\.theme) private var theme
    let hiddenLists: Int
    let kind: KindFilter
    let action: () -> Void

    var body: some View {
        Section {
            Button(action: action) {
                Label(text, systemImage: "eye.slash")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.ink2)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .bareRow()
        }
    }

    private var text: String {
        var parts: [String] = []
        if hiddenLists > 0 {
            parts.append(hiddenLists == 1 ? L("1 Liste ausgeblendet", "1 list hidden") : L("\(hiddenLists) Listen ausgeblendet", "\(hiddenLists) lists hidden"))
        }
        if kind != .all { parts.append(kind.title) }
        return parts.joined(separator: ", ")
    }
}
