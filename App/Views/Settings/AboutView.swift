import RestzeitCore
import SwiftUI

/// Hilfe und Info: Einführung, Neuigkeiten, Widgets, Datenschutz – und der Ort, an dem sich der Spielmodus versteckt.
struct AboutView: View {
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @AppStorage(SettingsKey.hannahUnlocked, store: AppGroup.defaults) private var hannahUnlocked = false
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    /// Lage der Kugel im Logo, siehe `StairScene`.
    @State private var position = 1.0
    @State private var showsIntro = false
    @State private var showsNews = false
    @State private var introPage = IntroPage.welcome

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
                    Button {
                        introPage = .welcome
                        showsIntro = true
                    } label: {
                        SettingsLabel(L("Einführung ansehen", "Watch the introduction"), symbol: "play.circle")
                            .padding(.vertical, 2)
                    }
                    Button {
                        showsNews = true
                    } label: {
                        SettingsLabel(L("Neu in \(News.version)", "New in \(News.version)"), symbol: "newspaper")
                            .padding(.vertical, 2)
                    }
                    NavigationLink(value: SettingsRoute.widgets) {
                        SettingsLabel(L("Widgets und Tasten einrichten", "Set up widgets and controls"), symbol: "square.grid.2x2")
                            .padding(.vertical, 2)
                    }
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
        .fullScreenCover(isPresented: $showsIntro) {
            IntroPager(page: $introPage, finishTitle: L("Fertig", "Done")) { showsIntro = false }
        }
        .sheet(isPresented: $showsNews) { NewsView(buttonTitle: L("Fertig", "Done")) }
        .navigationTitle(L("Hilfe und Info", "Help and info"))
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
        router.settingsPath = []
        router.selectedTab = .overview
        withAnimation { hannahActive = true }
        // Der Wechsel baut die Oberfläche neu auf. Das Blatt mit dem Namen kommt danach, sonst verschwände es gleich wieder.
        let router = router
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            router.showingHannahReveal = true
        }
    }

    private func row(_ symbol: String, _ title: String, _ text: String) -> some View {
        SettingsLabel(title, symbol: symbol, detail: text)
            .padding(.vertical, 2)
    }
}
