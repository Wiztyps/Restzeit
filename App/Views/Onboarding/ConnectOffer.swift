import RestzeitCore
import SwiftData
import SwiftUI

/// Bietet an, Kalender und Erinnerungen mit einem Tipp zu verbinden. Erscheint nach dem Update einmal von selbst
/// und später aus der leeren Übersicht heraus.
struct ConnectOffer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(MirrorService.self) private var mirror
    @Environment(ToastCenter.self) private var toasts
    @AppStorage(SettingsKey.connectOffered, store: AppGroup.defaults) private var wasOffered = false

    @State private var isConnecting = false
    @State private var wasDenied = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 26) {
                    HStack(spacing: 14) {
                        symbol("checklist")
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(theme.accent)
                        LogoView(size: 64)
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(theme.accent)
                        symbol("calendar")
                    }
                    .accessibilityHidden(true)
                    VStack(spacing: 8) {
                        Text(L("Immer auf demselben Stand", "Always in sync"))
                            .font(.title.weight(.bold))
                            .foregroundStyle(theme.ink)
                        Text(L("Verbinde \(AppInfo.name) mit Kalender und Erinnerungen. Danach läuft alles von selbst.",
                               "Connect \(AppInfo.name) to Calendar and Reminders. From then on, everything happens by itself."))
                            .foregroundStyle(theme.ink2)
                    }
                    .multilineTextAlignment(.center)
                    VStack(alignment: .leading, spacing: 16) {
                        point(L("Deine Einträge stehen auch im Apple Kalender und in Erinnerungen.", "Your entries also appear in Apple's Calendar and in Reminders."))
                        point(L("Neue Termine und Erinnerungen von dort erscheinen hier.", "New events and reminders from there appear here."))
                        point(L("Abgehakt ist abgehakt, egal in welcher App.", "Done is done, no matter in which app."))
                    }
                    if wasDenied { MissingAccess().multilineTextAlignment(.center) }
                }
                .padding(.horizontal, 28)
                .padding(.top, 44)
                .padding(.bottom, 20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 6) {
                Button(action: connect) {
                    if isConnecting { ProgressView().tint(theme.onAccent) } else { Text(L("Verbinden", "Connect")) }
                }
                .buttonStyle(MainButtonStyle())
                Button(wasDenied ? L("Schließen", "Close") : L("Später", "Later")) { close() }
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                Text(L("Was verbunden ist, bestimmst du jederzeit in den Einstellungen.", "You can change what is connected in Settings at any time."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
            }
            .disabled(isConnecting)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(theme.page.ignoresSafeArea())
        .interactiveDismissDisabled()
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.title2.weight(.semibold))
            .foregroundStyle(theme.accent)
            .frame(width: 56, height: 56)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func point(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "checkmark")
                .font(.body.weight(.bold))
                .foregroundStyle(theme.good)
                .accessibilityHidden(true)
            Text(text).foregroundStyle(theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func connect() {
        isConnecting = true
        Task {
            let isConnected = await mirror.connectEverything(context: context)
            isConnecting = false
            guard isConnected else {
                wasDenied = true
                return
            }
            let count = mirror.importedCount()
            toasts.show(
                count == 0 ? L("Verbunden", "Connected")
                    : L("Verbunden, \(AppText.entries(count)) übernommen", "Connected, \(AppText.entries(count)) added"),
                systemImage: "arrow.triangle.2.circlepath"
            )
            close()
        }
    }

    private func close() {
        wasOffered = true
        dismiss()
    }
}
