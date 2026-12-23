import RestzeitCore
import SwiftUI

/// Was sich mit einem Update geändert hat.
///
/// Für ein späteres Update hier Version, Überschrift und Punkte ersetzen, dann erscheint die Seite wieder einmal von
/// selbst. Ist nichts erzählenswert, bleibt die alte Version stehen und niemand sieht sie ein zweites Mal.
enum News {
    static let version = "1.1"

    struct Point: Identifiable {
        let symbol: String
        let title: String
        let text: String
        var id: String { symbol }
    }

    static var title: String { L("Restzeit heißt jetzt \(AppInfo.name)", "Restzeit is now \(AppInfo.name)") }
    static var subtitle: String { L("Deine Einträge sind alle noch da.", "All your entries are still here.") }

    static var points: [Point] {
        [
            Point(symbol: "arrow.triangle.2.circlepath", title: L("Kalender und Erinnerungen", "Calendar and Reminders"),
                  text: L("Auf Wunsch immer auf demselben Stand, auch beim Abhaken.",
                          "Kept in sync if you like, including what you check off.")),
            Point(symbol: "mic", title: L("Ein Satz genügt", "One sentence is enough"),
                  text: L("Getippt oder gesprochen: Datum, Uhrzeit und Ort erkennt die App.",
                          "Typed or spoken: the app recognizes date, time and place.")),
            Point(symbol: "paintpalette", title: L("Neues Aussehen", "A new look"),
                  text: L("Vier Farbthemen, hell und dunkel, und drei App-Symbole zur Wahl.",
                          "Four color themes, light and dark, and three app icons to choose from.")),
            Point(symbol: "square.grid.2x2", title: L("Widgets und Sperrbildschirm", "Widgets and Lock Screen"),
                  text: L("Ein Strich je Tag zeigt, wie viel Zeit bleibt. Kurz vor einem Termin läuft ein Countdown auf dem Sperrbildschirm.",
                          "One mark per day shows how much time is left. Shortly before an event, a countdown runs on the Lock Screen."))
        ]
    }
}

/// „Neu in 1.1“: erscheint nach dem Update einmal von selbst, später unter Einstellungen → Hilfe und Info.
/// Wer die App neu lädt, sieht stattdessen die Einführung.
struct NewsView: View {
    let buttonTitle: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @AppStorage(SettingsKey.newsSeen, store: AppGroup.defaults) private var newsSeen = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 32) {
                    VStack(spacing: 20) {
                        LogoView(size: 88)
                        VStack(spacing: 8) {
                            Text(News.title)
                                .font(.title.weight(.bold))
                                .foregroundStyle(theme.ink)
                                .accessibilityAddTraits(.isHeader)
                            Text(News.subtitle)
                                .foregroundStyle(theme.ink2)
                        }
                        .multilineTextAlignment(.center)
                    }
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(News.points) { point($0) }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 44)
                .padding(.bottom, 20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button(buttonTitle) { dismiss() }
                .buttonStyle(MainButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .frame(maxWidth: 520)
        }
        .background(theme.page.ignoresSafeArea())
        // Schon beim Erscheinen merken: Wer die App jetzt schließt, soll die Seite nicht noch einmal sehen.
        .onAppear { newsSeen = News.version }
    }

    private func point(_ point: News.Point) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: point.symbol)
                .font(.title2.weight(.medium))
                .foregroundStyle(theme.accent)
                .frame(width: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(point.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.ink)
                Text(point.text)
                    .font(.subheadline)
                    .foregroundStyle(theme.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
