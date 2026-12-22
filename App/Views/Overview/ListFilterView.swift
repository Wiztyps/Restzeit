import RestzeitCore
import SwiftData
import SwiftUI

/// Was die Übersicht zeigt: Aufgaben, Ereignisse und jede Liste einzeln. Verbundene Kalender sind hier auch Listen.
///
/// Die Auswahl gilt für „Alles“, „Listen“ und „Zeit“ gemeinsam und bleibt gespeichert. Ausgeblendetes verschwindet
/// nur aus dem Blick: Es wird weiter abgeglichen, steht im Kalender und lässt sich suchen.
struct ListFilterView: View {
    /// Führt zu „Kalender und Erinnerungen“, wo sich ein Kalender ganz abschalten lässt.
    var onManage: (() -> Void)?

    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @Query private var items: [CountdownItem]
    @AppStorage(SettingsKey.hiddenLists, store: AppGroup.defaults) private var hiddenRaw = ""
    @AppStorage(SettingsKey.kindFilter, store: AppGroup.defaults) private var kind = KindFilter.all

    var body: some View {
        let counts = activeCounts
        let groups = groups(counts)
        return Form {
            Group {
                Section {
                    SegmentBar(KindFilter.allCases.map { ($0, $0.shortTitle) }, selection: $kind)
                        .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10))
                } header: {
                    SectionTitle(title: L("Anzeigen", "Show"))
                }
                ForEach(groups) { group in
                    Section {
                        ForEach(group.lists) { list in
                            Toggle(isOn: visibility(of: list.categoryID)) { row(list) }
                        }
                    } header: {
                        header(group)
                    } footer: {
                        if group.id == groups.last?.id {
                            Text(L("Gilt für Alles, Listen und Zeit, dazu für Widgets und die Zahl am App-Symbol. Im Kalender und in der Suche findest du weiterhin alles.",
                                   "Applies to All, Lists and Time as well as widgets and the badge on the app icon. The calendar and search still show everything."))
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
        let categoryID: UUID?
        let title: String
        let symbol: String
        let colorHex: String
        let count: Int
        var id: String { categoryID?.uuidString ?? "ohne" }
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
        if let loose = counts[UUID?.none] {
            own.append(ListRow(categoryID: nil, title: L("Ohne Liste", "No list"), symbol: "tray", colorHex: ColorPalette.brandHex, count: loose))
        }
        return [
            ListGroup(id: L("Kalender", "Calendars"), lists: calendars),
            ListGroup(id: L("Erinnerungen", "Reminders"), lists: reminders),
            ListGroup(id: L("Eigene Listen", "My lists"), lists: own)
        ].filter { !$0.lists.isEmpty }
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
            Text("\(list.count)")
                .monospacedDigit()
                .foregroundStyle(theme.ink2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(list.title), \(AppText.entries(list.count))")
    }

    private func header(_ group: ListGroup) -> some View {
        let hidden = HiddenLists(raw: hiddenRaw)
        let isAllHidden = group.lists.allSatisfy { hidden.contains($0.categoryID) }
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

    private func visibility(of categoryID: UUID?) -> Binding<Bool> {
        let raw = $hiddenRaw
        return Binding(
            get: { !HiddenLists(raw: raw.wrappedValue).contains(categoryID) },
            set: { isVisible in
                var hidden = HiddenLists(raw: raw.wrappedValue)
                hidden.set(categoryID, hidden: !isVisible)
                raw.wrappedValue = hidden.raw
            }
        )
    }

    private func set(_ lists: [ListRow], hidden isHidden: Bool) {
        var hidden = HiddenLists(raw: hiddenRaw)
        for list in lists { hidden.set(list.categoryID, hidden: isHidden) }
        hiddenRaw = hidden.raw
    }
}

/// Dieselbe Auswahl als Blatt, aus der Übersicht heraus geöffnet.
struct ListFilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    var body: some View {
        NavigationStack {
            ListFilterView {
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

/// Steht am Ende der Übersicht, solange etwas ausgeblendet ist.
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
