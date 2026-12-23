import RestzeitCore
import SwiftUI

struct WidgetHelpView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        List {
            Group {
                Section {
                    row("timer", L("Ablaufende Zeit", "Running out"), L("Ein Strich je Tag, der noch bleibt. Die Stunden zählen live herunter.", "One mark for each day left. The hours count down live."))
                    row("calendar", "Countdown", L("Ein Eintrag und die Tage bis dahin, Aufgaben mit Kreis zum Abhaken.", "One entry and the days until then, tasks with a circle to check off."))
                    row("list.bullet", L("Anstehend", "Coming up"), L("Die nächsten Einträge als Liste, auf Wunsch nur eine Liste oder Art.", "The next entries as a list, optionally limited to one list or type."))
                    row("chart.bar", L("Überblick", "Overview"), L("Überfällig, heute und die nächsten sieben Tage in Zahlen.", "Overdue, today and the next seven days in numbers."))
                } header: {
                    SectionTitle(title: L("Diese Widgets gibt es", "Available widgets"))
                }
                Section {
                    step(1, L("Halte auf dem Home-Bildschirm eine freie Stelle gedrückt, bis die Symbole wackeln.", "Touch and hold an empty area of the Home Screen until the icons jiggle."))
                    step(2, L("Tippe oben links auf „Bearbeiten“, dann auf „Widget hinzufügen“, und suche nach \(AppInfo.name).", "Tap “Edit” at the top left, then “Add Widget”, and search for \(AppInfo.name)."))
                    step(3, L("Halte das Widget gedrückt und wähle „Widget bearbeiten“, um einen Eintrag oder eine Liste festzulegen.", "Touch and hold the widget and choose “Edit Widget” to pick an entry or a list."))
                } header: {
                    SectionTitle(title: L("Home-Bildschirm", "Home Screen"))
                }
                Section {
                    step(1, L("Halte den Sperrbildschirm gedrückt und tippe auf „Anpassen“.", "Touch and hold the Lock Screen and tap “Customize”."))
                    step(2, L("Tippe auf den Bereich unter der Uhrzeit und füge ein \(AppInfo.name)-Widget hinzu.", "Tap the area below the time and add a \(AppInfo.name) widget."))
                    step(3, L("Auch die beiden Tasten unten lassen sich dort tauschen: Entferne Taschenlampe oder Kamera, tippe auf das Plus und wähle \(AppInfo.name).", "You can also swap the two buttons at the bottom: remove the flashlight or camera, tap the plus and choose \(AppInfo.name)."))
                } header: {
                    SectionTitle(title: L("Sperrbildschirm", "Lock Screen"))
                } footer: {
                    Text(L("Im Widget Abgehaktes übernimmt die App beim nächsten Öffnen.", "Anything you check off in a widget is applied the next time you open the app."))
                }
                Section {
                    step(1, L("Öffne das Kontrollzentrum und tippe oben links auf das Plus.", "Open Control Center and tap the plus at the top left."))
                    step(2, L("Tippe auf „Steuerelement hinzufügen“ und suche nach \(AppInfo.name).", "Tap “Add a Control” and search for \(AppInfo.name)."))
                } header: {
                    SectionTitle(title: L("Kontrollzentrum", "Control Center"))
                } footer: {
                    Text(L("„Neuer Eintrag“ öffnet das Schreibfeld, „Einsprechen“ gleich das Mikrofon. Beides passt auch auf die Aktionstaste.",
                           "“New entry” opens the entry field, “Dictate” starts the microphone right away. Both also work with the Action button."))
                }
                if !AppGroup.isAvailable {
                    Section {
                        Label(L("In diesem Build ist keine App Group eingerichtet. Widgets können daher keine Daten anzeigen.",
                                "No App Group is set up in this build, so widgets cannot show any data."), systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                            .foregroundStyle(theme.over)
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Widgets und Tasten", "Widgets and controls"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ symbol: String, _ title: String, _ text: String) -> some View {
        SettingsLabel(title, symbol: symbol, detail: text)
            .padding(.vertical, 2)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(theme.accent)
                .frame(width: 26)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(theme.ink)
        }
    }
}
