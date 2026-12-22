import RestzeitCore
import SwiftData
import SwiftUI

/// Punktekonto, eigene Belohnungen und Regeln.
struct RewardsScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \RewardItem.cost) private var rewards: [RewardItem]
    @Query(sort: \PointEntry.date, order: .reverse) private var points: [PointEntry]
    @AppStorage(SettingsKey.rewardRules, store: AppGroup.defaults) private var rulesRaw = ""

    @State private var editing: RewardItem?
    @State private var showNew = false
    @State private var redeeming: RewardItem?
    @State private var showRedeem = false

    private var balance: Int { points.reduce(0) { $0 + $1.amount } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(rewards) { reward in
                            RewardCard(reward: reward, balance: balance) {
                                redeeming = reward
                                showRedeem = true
                            } onEdit: {
                                editing = reward
                            }
                        }
                    }
                    if rewards.isEmpty { suggestions }
                    addButton
                    rulesSection
                    historySection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(theme.page.ignoresSafeArea())
            .navigationTitle(L("Belohnungen", "Rewards"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { TodayLabel() }.withoutGlass()
                ToolbarItem(placement: .topBarTrailing) { PointsBadge(points: balance) }.withoutGlass()
            }
        }
        .sheet(item: $editing) { RewardEditor(reward: $0) }
        .sheet(isPresented: $showNew) { RewardEditor(reward: nil) }
        .alert(
            L("„\(redeeming?.name ?? "")“ einlösen?", "Redeem “\(redeeming?.name ?? "")”?"),
            isPresented: $showRedeem, presenting: redeeming
        ) { reward in
            Button(L("Einlösen für \(reward.cost)", "Redeem for \(reward.cost)")) {
                RewardBook.redeem(reward, in: context)
                toasts.show(L("Viel Spaß mit „\(reward.name)“!", "Enjoy “\(reward.name)”!"), systemImage: "gift.fill")
            }
            Button(L("Noch nicht", "Not yet"), role: .cancel) {}
        } message: { reward in
            Text(L("Danach bleiben dir \(balance - reward.cost) Punkte.", "You will have \(balance - reward.cost) points left."))
        }
    }

    // MARK: Abschnitte

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Wofür lohnt es sich?", "What's worth it?"))
                .font(.headline)
                .foregroundStyle(theme.ink)
            FlowLayout(spacing: 8) {
                ForEach(RewardIdea.all) { idea in
                    Button {
                        context.insert(RewardItem(name: idea.name, cost: idea.cost, symbolName: idea.symbol))
                        ItemActions.save(context)
                    } label: {
                        DetailChip(text: "\(idea.name), \(idea.cost)", systemImage: idea.symbol, tint: theme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
    }

    private var addButton: some View {
        Button {
            showNew = true
        } label: {
            Text(L("Eigene Belohnung anlegen", "Add your own reward"))
                .font(.headline)
                .foregroundStyle(theme.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .overlay {
                    Capsule().strokeBorder(theme.accent, style: StrokeStyle(lineWidth: 2.5, dash: [8, 6]))
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var rulesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Deine Regeln", "Your rules"))
                .font(.title3.weight(.bold))
                .foregroundStyle(theme.ink)
                .padding(.top, 8)
            VStack(spacing: 0) {
                rule(L("Aufgabe erledigt", "Task done"), \.basePoints, 0...200, step: 5)
                separator
                rule(L("Pünktlich", "On time"), \.onTimeBonus, 0...100, step: 5, prefix: "+")
                separator
                rule(L("\(rules.streakLength) Tage in Folge", "\(rules.streakLength) days in a row"), \.streakBonus, 0...500, step: 10, prefix: "+")
                separator
                rule(L("Tage für die Serie", "Days for the streak"), \.streakLength, 2...30, step: 1)
            }
            .padding(.horizontal, 16)
            .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
            Text(L("Im Editor kannst du einzelnen Aufgaben eine eigene Punktzahl geben.", "In the editor you can give individual tasks their own points."))
                .font(.footnote)
                .foregroundStyle(theme.ink2)
        }
    }

    private var rules: RewardRules { RewardRules.decode(rulesRaw) }

    private func rule(_ title: String, _ path: WritableKeyPath<RewardRules, Int>, _ range: ClosedRange<Int>, step: Int, prefix: String = "") -> some View {
        let raw = $rulesRaw
        let binding = Binding(
            get: { RewardRules.decode(raw.wrappedValue)[keyPath: path] },
            set: { value in
                var changed = RewardRules.decode(raw.wrappedValue)
                changed[keyPath: path] = value
                raw.wrappedValue = changed.encoded
            }
        )
        return Stepper(value: binding, in: range, step: step) {
            HStack {
                Text(title).foregroundStyle(theme.ink)
                Spacer()
                Text("\(prefix)\(binding.wrappedValue)")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(theme.accent)
            }
        }
        .padding(.vertical, 8)
    }

    private var separator: some View {
        Rectangle().fill(theme.line).frame(height: 1)
    }

    @ViewBuilder
    private var historySection: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(L("Zuletzt", "Recently"))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(theme.ink)
                    .padding(.top, 8)
                VStack(spacing: 0) {
                    ForEach(points.prefix(12)) { entry in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(entry.title).foregroundStyle(theme.ink).lineLimit(1)
                                Text(AppFormat.listDate(entry.date, isAllDay: true)).font(.caption).foregroundStyle(theme.ink2)
                            }
                            Spacer()
                            Text(entry.amount > 0 ? "+\(entry.amount)" : "−\(-entry.amount)")
                                .font(.headline)
                                .monospacedDigit()
                                .foregroundStyle(entry.amount > 0 ? theme.good : theme.ink2)
                        }
                        .padding(.vertical, 9)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 16)
                .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
            }
        }
    }
}

/// Vorschläge für den Anfang.
private struct RewardIdea: Identifiable {
    let name: String
    let cost: Int
    let symbol: String
    var id: String { symbol }

    static var all: [RewardIdea] {
        [
            RewardIdea(name: L("Ausschlafen", "Sleep in"), cost: 50, symbol: "bed.double.fill"),
            RewardIdea(name: L("Pizzaabend", "Pizza night"), cost: 100, symbol: "fork.knife"),
            RewardIdea(name: L("Kinoabend", "Movie night"), cost: 150, symbol: "film.fill"),
            RewardIdea(name: L("Wochenende im Zelt", "Camping weekend"), cost: 400, symbol: "tent.fill")
        ]
    }
}

private struct RewardCard: View {
    @Environment(\.theme) private var theme
    let reward: RewardItem
    let balance: Int
    let onRedeem: () -> Void
    let onEdit: () -> Void

    var body: some View {
        let isReady = balance >= reward.cost
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: reward.symbolName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(isReady ? theme.onMain : theme.accent)
                    .frame(width: 52, height: 52)
                    .background(isReady ? theme.main : theme.fill, in: Circle())
                    .accessibilityHidden(true)
                Spacer()
                Button(action: onEdit) {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(theme.ink2)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("„\(reward.name)“ bearbeiten", "Edit “\(reward.name)”"))
            }
            Text(reward.name)
                .font(.headline)
                .foregroundStyle(theme.ink)
                .lineLimit(2)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            if isReady {
                Button(action: onRedeem) {
                    Text(L("Einlösen, \(reward.cost)", "Redeem, \(reward.cost)"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.onMain)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(theme.main, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    PointsBar(fraction: Double(balance) / Double(reward.cost))
                    Text(L("noch \(reward.cost - balance) Punkte", "\(reward.cost - balance) points to go"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.ink2)
                }
                .frame(minHeight: 44)
            }
        }
        .padding(14)
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
    }
}

/// Belohnung anlegen oder ändern.
private struct RewardEditor: View {
    let reward: RewardItem?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @State private var name: String
    @State private var cost: Int
    @State private var symbol: String

    init(reward: RewardItem?) {
        self.reward = reward
        _name = State(initialValue: reward?.name ?? "")
        _cost = State(initialValue: reward?.cost ?? 100)
        _symbol = State(initialValue: reward?.symbolName ?? "gift.fill")
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        TextField(L("z. B. Kinoabend", "e.g. movie night"), text: $name)
                            .font(.title3.weight(.semibold))
                        Stepper(value: $cost, in: 10...5000, step: 10) {
                            LabeledContent(L("Kosten", "Cost"), value: L("\(cost) Punkte", "\(cost) points"))
                        }
                        NavigationLink {
                            SymbolPickerView(selection: $symbol, colorHex: "#D6246E")
                        } label: {
                            LabeledContent(L("Symbol", "Symbol")) {
                                Image(systemName: symbol).foregroundStyle(theme.accent)
                            }
                        }
                    }
                    if let reward {
                        Section {
                            Button(L("Belohnung löschen", "Delete reward"), role: .destructive) {
                                context.delete(reward)
                                ItemActions.save(context)
                                dismiss()
                            }
                        }
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(reward == nil ? L("Neue Belohnung", "New reward") : L("Belohnung", "Reward"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Abbrechen", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Fertig", "Done")) { save() }
                        .disabled(trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        if let reward {
            reward.name = trimmed
            reward.cost = cost
            reward.symbolName = symbol
        } else {
            context.insert(RewardItem(name: trimmed, cost: cost, symbolName: symbol))
        }
        ItemActions.save(context)
        dismiss()
    }
}
