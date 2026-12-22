import RestzeitCore
import SwiftUI

/// Über die App – und der Ort, an dem sich der Spielmodus versteckt.
struct AboutView: View {
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Environment(AppRouter.self) private var router
    @AppStorage(SettingsKey.hannahUnlocked, store: AppGroup.defaults) private var hannahUnlocked = false
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    /// Lage der Kugel im Logo, siehe `LogoView`.
    @State private var position = 1.0

    var body: some View {
        List {
            Group {
                Section {
                    VStack(spacing: 10) {
                        Button(action: tapped) {
                            logo
                                .padding(8)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L("App-Symbol", "App icon"))
                        Text(AppInfo.name)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(theme.ink)
                        Text("Version \(AppInfo.version)")
                            .font(.footnote)
                            .foregroundStyle(theme.ink2)
                    }
                    .frame(maxWidth: .infinity)
                    .bareRow(top: 8, bottom: 8)
                    .sensoryFeedback(.impact, trigger: position)
                }
                Section {
                    row("checklist", L("Aufgaben", "Tasks"), L("Werden abgehakt. Was nicht erledigt ist, bleibt überfällig stehen.", "Get checked off. Whatever isn't done stays overdue."))
                    row("star", L("Ereignisse", "Events"), L("Zählen bis zum Termin herunter und danach wieder hoch.", "Count down to their date and up again afterwards."))
                    row("arrow.triangle.2.circlepath", L("Ab Erledigung", "After completion"), L("Das Intervall beginnt am Tag der Erledigung neu. Gut für Ölwechsel, Filter und Vorsorge.", "The interval restarts on the day you finish. Good for oil changes, filters and check-ups."))
                    row("sparkles", L("Kleiner Tipp", "Little tip"), L("Tippe oben auf das Symbol, bis die Kugel unten ist. Was wartet da wohl?", "Tap the icon above until the ball is at the bottom. I wonder what's waiting there."))
                } header: {
                    SectionTitle(title: L("So funktioniert es", "How it works"))
                }
                Section {
                    Text(L("Deine Daten bleiben auf deinem Gerät und, falls eingeschaltet, in deiner privaten iCloud. Es gibt keine Konten, keine Werbung und keine Auswertung. Eingesprochenes erkennt das iPhone selbst, ohne Internet.",
                           "Your data stays on your device and, if turned on, in your private iCloud. There are no accounts, no ads and no analytics. Dictation is recognized on the iPhone itself, without the internet."))
                        .font(.footnote)
                        .foregroundStyle(theme.ink)
                    Link(destination: AppLinks.privacy) {
                        Label(L("Datenschutzerklärung", "Privacy policy"), systemImage: "hand.raised")
                    }
                    Link(destination: AppLinks.support) {
                        Label(L("Hilfe und Kontakt", "Help and contact"), systemImage: "questionmark.circle")
                    }
                } header: {
                    SectionTitle(title: L("Datenschutz und Hilfe", "Privacy and help"))
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Über \(AppInfo.name)", "About \(AppInfo.name)"))
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var logo: some View {
        if hannahActive {
            AppIconPreview(design: .schlange, size: 112)
        } else {
            LogoView(position: position)
        }
    }

    /// Jedes Antippen lässt die Kugel eine Stufe tiefer hüpfen. Ist sie unten hinaus, kommt die Schlange.
    private func tapped() {
        guard !hannahActive else { return }
        if position < 4 {
            withAnimation(.linear(duration: 0.45)) { position += 1 }
            return
        }
        guard !hannahUnlocked else {
            position = 0
            return
        }
        hannahUnlocked = true
        toasts.show(
            L("\(HannahInfo.name) gefunden! Du kannst sie in den Einstellungen wieder ausschalten.",
              "You found \(HannahInfo.name)! You can turn it off again in Settings."),
            systemImage: "sparkles"
        )
        router.settingsPath = []
        router.selectedTab = .overview
        withAnimation { hannahActive = true }
    }

    private func row(_ symbol: String, _ title: String, _ text: String) -> some View {
        SettingsLabel(title, symbol: symbol, detail: text)
            .padding(.vertical, 2)
    }
}
