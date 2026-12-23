import RestzeitCore
import SwiftData
import SwiftUI

/// Auswahl für den PDF-Export und anschließendes Teilen.
struct PDFExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Query(sort: \CountdownItem.dueDate) private var items: [CountdownItem]
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @State private var scope: ListScope
    @State private var includesNotes = true
    @State private var includesCheckboxes = true
    @State private var includesCompleted = false
    @State private var file: URL?
    @State private var errorMessage: String?

    init(scope: ListScope = .all) {
        _scope = State(initialValue: scope)
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker(L("Inhalt", "Content"), selection: $scope) {
                            ForEach([ListScope.all, .scheduled, .today, .week, .overdue, .unscheduled], id: \.self) { Text($0.title).tag($0) }
                            ForEach(categories) { Text($0.name).tag(ListScope.category($0.id)) }
                        }
                        Toggle(L("Notizen und Unterlisten", "Notes and checklists"), isOn: $includesNotes)
                        Toggle(L("Kästchen zum Abhaken", "Boxes to tick off"), isOn: $includesCheckboxes)
                        Toggle(L("Erledigte Einträge", "Completed entries"), isOn: $includesCompleted)
                    } footer: {
                        Text(L("Es entsteht eine A4-Liste, geordnet nach Dringlichkeit.", "Creates an A4 list, sorted by urgency."))
                    }
                    if let errorMessage {
                        Section { Text(errorMessage).foregroundStyle(theme.over) }
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(L("Als PDF exportieren", "Export as PDF"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Group {
                    if let file {
                        ShareLink(item: file) { Text(L("PDF teilen oder sichern", "Share or save PDF")) }
                    } else {
                        Button(L("PDF erstellen", "Create PDF")) { create() }
                    }
                }
                .buttonStyle(MainButtonStyle())
                .padding(16)
            }
            .onChange(of: scope) { file = nil }
            .onChange(of: includesNotes) { file = nil }
            .onChange(of: includesCheckboxes) { file = nil }
            .onChange(of: includesCompleted) { file = nil }
        }
        .presentationDetents([.medium, .large])
    }

    private func create() {
        let now = Date.now
        let hidden = AppSettings.hiddenLists, showsEvents = AppSettings.eventsInOverview
        let visible = items.filter { item in
            guard scope.contains(item, now: now) else { return false }
            if case .category = scope { return true }
            guard showsEvents || item.kind == .task, !hidden.hides(item) else { return false }
            return !AppSettings.workspacesEnabled || AppSettings.workspace.contains(item.workspaceRaw)
        }
        let byID = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let sections = OverviewPlanner.groups(
            visible.map(\.overviewEntry), now: now, calendar: AppFormat.calendar, showCompleted: includesCompleted
        ).map { group in
            PDFExporter.Section(title: group.kind.title, items: group.ids.compactMap { byID[$0] })
        }
        do {
            file = try PDFExporter.export(
                title: title, sections: sections,
                options: .init(includesNotes: includesNotes, includesCheckboxes: includesCheckboxes), now: now
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var title: String {
        if case .category(let id) = scope, let category = categories.first(where: { $0.id == id }) { return category.name }
        return scope == .all ? AppInfo.name : scope.title
    }
}
