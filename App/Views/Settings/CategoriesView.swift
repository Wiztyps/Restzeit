import EventKit
import RestzeitCore
import SwiftData
import SwiftUI

/// Listen verwalten (anlegen, bearbeiten, sortieren, löschen).
struct CategoriesView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @State private var editingCategory: ItemCategory?
    @State private var showNewCategory = false

    var body: some View {
        List {
            Group {
                if !categories.isEmpty {
                    Section {
                        NavigationLink(value: SettingsRoute.listFilter) {
                            SettingsLabel(L("Ein- und ausblenden", "Show and hide"), symbol: "eye",
                                          detail: L("Was Übersicht, Kalender und Widgets zeigen", "What the overview, calendar and widgets show"))
                        }
                    }
                }
                if categories.isEmpty {
                    EmptyHint(
                        title: L("Keine Listen", "No lists"), systemImage: "folder",
                        message: L("Listen ordnen deine Einträge und geben ihnen eine Farbe.", "Lists organize your entries and give them a color.")
                    )
                }
                ForEach(categories) { category in
                    Button {
                        editingCategory = category
                    } label: {
                        HStack(spacing: 12) {
                            ItemIcon(symbol: category.symbolName, colorHex: category.colorHex, size: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(category.name)
                                    .foregroundStyle(theme.ink)
                                if let detail = detail(category) {
                                    Text(detail)
                                        .font(.caption)
                                        .foregroundStyle(theme.ink2)
                                }
                            }
                            Spacer()
                            Text("\(category.activeItemCount)")
                                .foregroundStyle(theme.ink2)
                                .monospacedDigit()
                        }
                    }
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Listen", "Lists"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewCategory = true
                } label: {
                    Label(L("Neue Liste", "New list"), systemImage: "plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
        .sheet(item: $editingCategory) { CategoryEditorView(category: $0) }
        .sheet(isPresented: $showNewCategory) { CategoryEditorView(category: nil) }
    }

    private func detail(_ category: ItemCategory) -> String? {
        var parts: [String] = []
        if workspacesEnabled { parts.append(Workspace.title(raw: category.spaceRaw)) }
        if let link = mirror.link(forCategory: category.id) {
            parts.append(link.kind == .reminder ? L("mit Erinnerungen verbunden", "connected to Reminders") : L("mit Kalender verbunden", "connected to Calendar"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let category = categories[index]
            mirror.connect(category, to: nil, kind: .reminder)
            context.delete(category)
        }
        ItemActions.save(context)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = categories
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, category) in ordered.enumerated() where category.sortOrder != index {
            category.sortOrder = index
        }
        ItemActions.save(context)
    }
}

struct CategoryEditorView: View {
    let category: ItemCategory?
    var onCreate: ((ItemCategory) -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(CalendarImportService.self) private var access
    @Environment(MirrorService.self) private var mirror
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false

    @State private var name: String
    @State private var colorHex: String?
    @State private var symbolName: String
    @State private var symbolWasChosen: Bool
    @State private var space: String
    @State private var errorMessage: String?
    @State private var showDelete = false
    @FocusState private var isFocused: Bool

    init(category: ItemCategory?, onCreate: ((ItemCategory) -> Void)? = nil) {
        self.category = category
        self.onCreate = onCreate
        _name = State(initialValue: category?.name ?? "")
        _colorHex = State(initialValue: category?.colorHex ?? ColorPalette.listHex)
        _symbolName = State(initialValue: category?.symbolName ?? "folder.fill")
        _symbolWasChosen = State(initialValue: category != nil)
        _space = State(initialValue: category?.spaceRaw ?? (AppSettings.workspace == .work ? Workspace.work.rawValue : ""))
    }

    private var resolvedColor: String { colorHex ?? ColorPalette.brandHex }
    private var isEmpty: Bool { name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        HStack(spacing: 12) {
                            ItemIcon(symbol: symbolName, colorHex: resolvedColor, size: 36)
                            TextField(L("Name", "Name"), text: $name)
                                .font(.title3.weight(.semibold))
                                .focused($isFocused)
                        }
                        NavigationLink {
                            SymbolPickerView(selection: symbolBinding, colorHex: resolvedColor)
                        } label: {
                            Text(L("Symbol", "Symbol"))
                        }
                        ColorPaletteRow(selection: $colorHex, allowsAutomatic: false)
                    }
                    if workspacesEnabled {
                        Section {
                            Picker(L("Bereich", "Space"), selection: $space) {
                                Text(Workspace.personal.title).tag("")
                                Text(Workspace.work.title).tag(Workspace.work.rawValue)
                                Text(Workspace.title(raw: Workspace.bothRaw)).tag(Workspace.bothRaw)
                            }
                        }
                    }
                    if let category { linkSection(category) }
                    if category != nil {
                        Section {
                            Button(L("Liste löschen", "Delete list"), role: .destructive) { showDelete = true }
                        }
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(category == nil ? L("Neue Liste", "New list") : L("Liste", "List"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(category == nil ? L("Hinzufügen", "Add") : L("Fertig", "Done")) { save() }
                        .disabled(isEmpty)
                }
            }
            .onAppear {
                access.refreshStatus()
                if category == nil { isFocused = true }
            }
            .onChange(of: name) { _, newName in
                if !symbolWasChosen {
                    let guess = SymbolGuesser.symbol(for: newName, kind: .task)
                    symbolName = guess == SymbolGuesser.symbol(for: "", kind: .task) ? "folder.fill" : guess
                }
            }
            .confirmationDialog(L("Liste löschen?", "Delete list?"), isPresented: $showDelete, titleVisibility: .visible) {
                Button(L("Liste löschen", "Delete list"), role: .destructive) { delete() }
            } message: {
                Text(L("Die Einträge bleiben erhalten und stehen danach ohne Liste da. In Kalender und Erinnerungen ändert sich nichts.",
                       "The entries are kept without a list. Nothing changes in Calendar or Reminders."))
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var symbolBinding: Binding<String> {
        Binding(
            get: { symbolName },
            set: {
                symbolName = $0
                symbolWasChosen = true
            }
        )
    }

    /// Verbindung mit einer Erinnerungsliste oder einem Kalender.
    private func linkSection(_ category: ItemCategory) -> some View {
        let link = mirror.link(forCategory: category.id)
        return Section {
            if access.hasReminderAccess || access.hasEventAccess {
                Menu {
                    Button(mirror.isAutomatic ? L("In „\(AppInfo.name)“ führen", "Keep in “\(AppInfo.name)”") : L("Nicht abgleichen", "Don't sync")) {
                        mirror.connect(category, to: nil, kind: .reminder)
                    }
                    if access.hasReminderAccess {
                        Section(L("Erinnerungen", "Reminders")) {
                            Button {
                                createList(for: category)
                            } label: {
                                Label(L("Neue Liste „\(category.name)“ anlegen", "Create new list “\(category.name)”"), systemImage: "plus")
                            }
                            ForEach(access.calendars(for: .reminder).filter { !mirror.isHome($0.id) }) { info in
                                Button(info.title) { mirror.connect(category, to: info, kind: .reminder) }
                            }
                        }
                    }
                    if access.hasEventAccess {
                        Section(L("Kalender", "Calendars")) {
                            ForEach(access.calendars(for: .event).filter { !mirror.isHome($0.id) && $0.isWritable }) { info in
                                Button(info.title) { mirror.connect(category, to: info, kind: .event) }
                            }
                        }
                    }
                } label: {
                    LabeledContent(L("Abgleichen mit", "Sync with"), value: link?.title ?? (mirror.isAutomatic ? AppInfo.name : L("Nichts", "Nothing")))
                }
                if let errorMessage {
                    Text(errorMessage).font(.footnote).foregroundStyle(theme.over)
                }
            } else {
                Text(L("Zum Abgleichen erlaubst du zuerst den Zugriff unter Einstellungen, Kalender und Erinnerungen.",
                       "To sync, first allow access in Settings, Calendar and Reminders."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
            }
        } header: {
            SectionTitle(title: L("Kalender und Erinnerungen", "Calendar and Reminders"))
        } footer: {
            if link != nil {
                Text(L("Neue Einträge dieser Liste landen auch dort.", "New entries in this list also go there."))
            }
        }
    }

    private func createList(for category: ItemCategory) {
        do {
            try mirror.createReminderList(for: category)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let category {
            category.name = trimmed
            category.colorHex = resolvedColor
            category.symbolName = symbolName
            category.spaceRaw = space
        } else {
            let created = ItemCategory(
                name: trimmed,
                colorHex: resolvedColor,
                symbolName: symbolName,
                sortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1,
                spaceRaw: space
            )
            context.insert(created)
            onCreate?(created)
        }
        ItemActions.save(context)
        dismiss()
    }

    private func delete() {
        guard let category else { return }
        mirror.connect(category, to: nil, kind: .reminder)
        context.delete(category)
        ItemActions.save(context)
        dismiss()
    }
}
