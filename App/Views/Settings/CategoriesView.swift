import RestzeitCore
import SwiftData
import SwiftUI

/// Kategorien verwalten (anlegen, bearbeiten, sortieren, löschen).
struct CategoriesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]
    @State private var editingCategory: ItemCategory?
    @State private var showNewCategory = false

    var body: some View {
        List {
            if categories.isEmpty {
                ContentUnavailableView(
                    "Keine Kategorien",
                    systemImage: "folder",
                    description: Text("Kategorien helfen beim Filtern und färben Einträge ein.")
                )
            }
            ForEach(categories) { category in
                Button {
                    editingCategory = category
                } label: {
                    HStack(spacing: 12) {
                        ItemIcon(symbol: category.symbolName, colorHex: category.colorHex, size: 32)
                        Text(category.name)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(category.activeItemCount)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }
            .onDelete(perform: delete)
            .onMove(perform: move)
        }
        .navigationTitle("Kategorien")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewCategory = true
                } label: {
                    Label("Neue Kategorie", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
        .sheet(item: $editingCategory) { category in
            CategoryEditorView(category: category)
        }
        .sheet(isPresented: $showNewCategory) {
            CategoryEditorView(category: nil)
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(categories[index])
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
    @Query(sort: \ItemCategory.sortOrder) private var categories: [ItemCategory]

    @State private var name: String
    @State private var colorHex: String?
    @State private var symbolName: String

    init(category: ItemCategory?, onCreate: ((ItemCategory) -> Void)? = nil) {
        self.category = category
        self.onCreate = onCreate
        _name = State(initialValue: category?.name ?? "")
        _colorHex = State(initialValue: category?.colorHex ?? ColorPalette.hexValues[6])
        _symbolName = State(initialValue: category?.symbolName ?? "folder.fill")
    }

    private var resolvedColor: String { colorHex ?? ColorPalette.brandHex }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        ItemIcon(symbol: symbolName, colorHex: resolvedColor, size: 36)
                        TextField("Name", text: $name)
                            .font(.title3.weight(.semibold))
                    }
                }
                Section("Farbe") {
                    ColorPaletteRow(selection: $colorHex, allowsAutomatic: false)
                }
                Section("Symbol") {
                    NavigationLink {
                        SymbolPickerView(selection: $symbolName, colorHex: resolvedColor)
                    } label: {
                        LabeledContent("Symbol") {
                            Image(systemName: symbolName)
                                .foregroundStyle(Color(hex: resolvedColor))
                        }
                    }
                }
            }
            .navigationTitle(category == nil ? "Neue Kategorie" : "Kategorie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(category == nil ? "Hinzufügen" : "Fertig") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let category {
            category.name = trimmed
            category.colorHex = resolvedColor
            category.symbolName = symbolName
            // Einträge der Kategorie als geändert markieren (Widgets, Sync).
            for item in category.items ?? [] { item.touch() }
        } else {
            let created = ItemCategory(
                name: trimmed,
                colorHex: resolvedColor,
                symbolName: symbolName,
                sortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1
            )
            context.insert(created)
            onCreate?(created)
        }
        ItemActions.save(context)
        dismiss()
    }
}
