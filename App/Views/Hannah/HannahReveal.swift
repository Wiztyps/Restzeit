import RestzeitCore
import SwiftUI

/// Erscheint einmal, wenn jemand den Spielmodus gefunden hat. Nur hier und am Schalter in den Einstellungen
/// steht sein Name; die Übersicht heißt weiter wie die App.
struct HannahReveal: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            // Mittig, solange Platz ist; bei großer Schrift lässt sich der Text scrollen.
            GeometryReader { proxy in
                ScrollView {
                    message.frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            VStack(spacing: 14) {
                Button(L("Los geht’s", "Let’s go")) { dismiss() }
                    .buttonStyle(MainButtonStyle())
                Text(L("Unter „Mehr“ gibt es die Schlange auch in Marine. Ausschalten kannst du den Modus dort jederzeit.",
                       "Under “More” the snake also comes in navy. You can turn the mode off there at any time."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(theme.page.ignoresSafeArea())
    }

    private var message: some View {
        VStack(spacing: 34) {
            VStack(spacing: 0) {
                SnakeHead()
                SnakeTail(index: 0)
            }
            VStack(spacing: 8) {
                Text(L("Gefunden!", "You found it!"))
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                name
                Text(L("Deine Liste ist jetzt eine Schlange. Füttere sie mit Aufgaben, sammle Punkte und löse sie gegen eigene Belohnungen ein.",
                       "Your list is now a snake. Feed it tasks, collect points and trade them for rewards of your own."))
                    .foregroundStyle(theme.ink2)
                    .padding(.top, 4)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)
        }
        .padding(.vertical, 20)
    }

    private var name: some View {
        HStack(spacing: 9) {
            Text(HannahInfo.shortName)
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(HannahInfo.suffix)
                .font(.footnote.weight(.bold))
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(theme.fill, in: Capsule())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HannahInfo.name)
        .accessibilityAddTraits(.isHeader)
    }
}
