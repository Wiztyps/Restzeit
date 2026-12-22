import RestzeitCore
import SwiftUI

/// Zeigt, was Restzeit erkannt hat. Alles lässt sich vor dem Hinzufügen ändern.
struct ShareView: View {
    @Bindable var model: ShareModel
    let onCancel: () -> Void
    let onAdd: () -> Void
    @State private var isSaving = false

    private let theme = AppTheme.selected

    var body: some View {
        NavigationStack {
            content
                .background(theme.page.ignoresSafeArea())
                .navigationTitle(model.drafts.count > 1 ? L("Neue Einträge", "New entries") : L("Neuer Eintrag", "New entry"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Abbrechen", "Cancel"), action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(addTitle) {
                            isSaving = true
                            onAdd()
                        }
                        .fontWeight(.semibold)
                        .disabled(isSaving || model.chosen.isEmpty || !AppGroup.isAvailable)
                    }
                }
        }
        .environment(\.theme, theme)
        .environment(\.locale, AppFormat.locale)
        .tint(theme.accent)
        .fontDesign(theme.fontDesign)
    }

    private var addTitle: String {
        model.drafts.count > 1 ? L("\(model.chosen.count) hinzufügen", "Add \(model.chosen.count)") : L("Hinzufügen", "Add")
    }

    @ViewBuilder
    private var content: some View {
        if !AppGroup.isAvailable {
            message(L("In diesem Build ist keine App Group eingerichtet. Ohne sie kann \(AppName.current) nichts entgegennehmen.",
                      "No App Group is set up in this build. Without it, \(AppName.current) cannot receive anything."))
        } else if model.isLoading {
            ProgressView(L("\(AppName.current) liest mit …", "\(AppName.current) is reading …"))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.drafts.count == 1 {
            DraftForm(draft: $model.drafts[0], model: model)
        } else {
            list
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(theme.ink2)
            .multilineTextAlignment(.center)
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Mehrere Termine, z. B. aus einer Kalenderdatei.
    private var list: some View {
        List {
            Section {
                ForEach($model.drafts) { draft in
                    DraftRow(draft: draft)
                }
            }
            .listRowBackground(theme.card)
            CategorySection(model: model)
        }
        .scrollContentBackground(.hidden)
    }
}

/// Zeile in der Liste mehrerer Entwürfe: links übernehmen oder weglassen, antippen zum Bearbeiten.
private struct DraftRow: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ShareDraft

    var body: some View {
        NavigationLink {
            DraftForm(draft: $draft, model: nil)
                .navigationTitle(L("Eintrag", "Entry"))
        } label: {
            HStack(spacing: 12) {
                Button {
                    draft.isIncluded.toggle()
                } label: {
                    Image(systemName: draft.isIncluded ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(draft.isIncluded ? theme.accent : theme.ink2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(draft.isIncluded ? L("Nicht übernehmen", "Leave out") : L("Übernehmen", "Include"))
                VStack(alignment: .leading, spacing: 2) {
                    Text(draft.entry.title)
                        .fontWeight(.medium)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                    Text(draft.hasDate ? AppFormat.listDate(draft.date, isAllDay: draft.entry.isAllDay) : AppText.noDate)
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                }
            }
        }
    }
}

/// Formular für einen Entwurf.
private struct DraftForm: View {
    @Environment(\.theme) private var theme
    @Binding var draft: ShareDraft
    /// Nur bei einem einzelnen Eintrag steht die Listenauswahl direkt im Formular.
    let model: ShareModel?

    var body: some View {
        Form {
            Group {
                Section {
                    TextField(L("Titel", "Title"), text: $draft.entry.title, axis: .vertical)
                        .font(.title3.weight(.semibold))
                    Picker(L("Art", "Type"), selection: $draft.entry.kind) {
                        Text(AppText.kindName(.task)).tag(ItemKind.task)
                        Text(AppText.kindName(.event)).tag(ItemKind.event)
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle(L("Termin", "Date"), isOn: $draft.hasDate.animation())
                    if draft.hasDate {
                        DatePicker(L("Wann", "When"), selection: $draft.date,
                                   displayedComponents: draft.entry.isAllDay ? [.date] : [.date, .hourAndMinute])
                        Toggle(L("Ganztägig", "All day"), isOn: $draft.entry.isAllDay.animation())
                        if draft.entry.durationMinutes > 0 {
                            LabeledContent(L("Dauer", "Duration"), value: AppText.length(minutes: draft.entry.durationMinutes))
                        }
                        if draft.entry.rule.isRepeating {
                            LabeledContent(L("Wiederholung", "Repeats"), value: AppText.ruleDescription(draft.entry.rule))
                        }
                    }
                }
                Section {
                    field("mappin.and.ellipse", L("Ort", "Location"), $draft.entry.location)
                    field("link", "Link", $draft.entry.link)
                    field("person", L("Kontakt", "Contact"), $draft.entry.contact)
                }
            }
            .listRowBackground(theme.card)
            if let model { CategorySection(model: model) }
            Section {
                TextField(L("Notizen", "Notes"), text: $draft.entry.notes, axis: .vertical)
                    .lineLimit(3...14)
            }
            .listRowBackground(theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(theme.page.ignoresSafeArea())
    }

    private func field(_ symbol: String, _ title: String, _ text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(theme.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            TextField(title, text: text, axis: .vertical)
                .lineLimit(1...3)
        }
    }
}

private struct CategorySection: View {
    @Environment(\.theme) private var theme
    @Bindable var model: ShareModel

    var body: some View {
        if !model.categories.isEmpty {
            Section {
                Picker(L("Liste", "List"), selection: $model.categoryID) {
                    Text(L("Keine", "None")).tag(UUID?.none)
                    ForEach(model.categories) { category in
                        Label(category.name, systemImage: category.symbolName).tag(UUID?.some(category.id))
                    }
                }
            }
            .listRowBackground(theme.card)
        }
    }
}
