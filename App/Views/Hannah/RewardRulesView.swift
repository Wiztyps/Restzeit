import RestzeitCore
import SwiftUI

/// Wie viele Punkte es im Spielmodus gibt. Steht unter „Mehr“, damit die Seite „Belohnungen“ frei davon bleibt:
/// Regeln legt man einmal fest und braucht sie danach selten.
struct RewardRulesView: View {
    @Environment(\.theme) private var theme
    @AppStorage(SettingsKey.rewardRules, store: AppGroup.defaults) private var rulesRaw = ""

    private var rules: RewardRules { RewardRules.decode(rulesRaw) }

    var body: some View {
        Form {
            Group {
                Section {
                    rule(L("Aufgabe erledigt", "Task done"), \.basePoints, 0...200, step: 5)
                    rule(L("Pünktlich", "On time"), \.onTimeBonus, 0...100, step: 5, prefix: "+")
                } header: {
                    SectionTitle(title: L("Pro Aufgabe", "Per task"))
                } footer: {
                    Text(L("Beim Bearbeiten kannst du einer Aufgabe eine eigene Punktzahl geben.", "When editing a task, you can give it its own points."))
                }
                Section {
                    rule(L("Tage in Folge", "Days in a row"), \.streakLength, 2...30, step: 1)
                    rule(L("Bonus", "Bonus"), \.streakBonus, 0...500, step: 10, prefix: "+")
                } header: {
                    SectionTitle(title: L("Serie", "Streak"))
                } footer: {
                    Text(L("Erledigst du \(rules.streakLength) Tage in Folge etwas, gibt es \(rules.streakBonus) Punkte extra.",
                           "Get something done \(rules.streakLength) days in a row and you earn \(rules.streakBonus) extra points."))
                }
                if rules != RewardRules() {
                    Section {
                        Button(L("Auf Standard zurücksetzen", "Reset to defaults")) { rulesRaw = "" }
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Punkteregeln", "Point rules"))
        .navigationBarTitleDisplayMode(.inline)
    }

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
    }
}
