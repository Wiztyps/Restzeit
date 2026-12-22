import RestzeitCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Erster Start: ein kurzer Überblick auf einer Seite, dann geht es los.
struct OnboardingView: View {
    let onFinish: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @State private var page = 0
    /// Lage der Kugel im Logo; sie hüpft zur Begrüßung eine Stufe hinunter.
    @State private var ball = 0.0
    @State private var showRestorePicker = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var notificationsAsked = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                Group {
                    if page == 0 { introduction } else { start }
                }
                .padding(.horizontal, 28)
                .padding(.top, 44)
                .padding(.bottom, 24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            if page == 0 {
                Button(L("Weiter", "Continue")) { withAnimation { page = 1 } }
                    .buttonStyle(MainButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
            }
        }
        .background(theme.page.ignoresSafeArea())
        .onAppear {
            withAnimation(.linear(duration: 0.55).delay(0.6)) { ball = 1 }
        }
        .fileImporter(isPresented: $showRestorePicker, allowedContentTypes: [.json]) { result in
            do { try restore(from: result.get()) } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
        .alert(L("Wiederherstellung fehlgeschlagen", "Restore failed"), isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private var introduction: some View {
        VStack(spacing: 30) {
            LogoView(position: ball, size: 120)
            VStack(spacing: 8) {
                Text(L("Willkommen bei Restzeit", "Welcome to Restzeit"))
                    .font(.largeTitle.weight(.bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                Text(L("Aufgaben, Fristen und Termine mit der Zeit, die dir noch bleibt.", "Tasks, deadlines and events with the time you have left."))
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
            }
            VStack(alignment: .leading, spacing: 18) {
                point("checkmark.circle", L("Nichts geht verloren", "Nothing gets lost"),
                      L("Was du nicht schaffst, bleibt offen, bis du es erledigst.", "Whatever you don't finish stays open until you do."))
                point("arrow.triangle.2.circlepath", L("Verbunden", "Connected"),
                      L("Kalender und Erinnerungen laufen auf Wunsch in beide Richtungen mit.", "Calendar and Reminders can stay in sync both ways."))
                point("mic", L("Schnell notiert", "Quickly noted"),
                      L("Tippe oder sprich „Zahnarzt am 5. Januar um 10“, den Rest erkennt die App.", "Type or say “dentist on January 5 at 10”, the app works out the rest."))
            }
        }
    }

    private func point(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(theme.accent)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(theme.ink)
                Text(text).font(.subheadline).foregroundStyle(theme.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var start: some View {
        VStack(spacing: 24) {
            Text(L("Womit möchtest du beginnen?", "How would you like to start?"))
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(theme.ink)
            Button {
                Task {
                    await NotificationService.shared.requestAuthorization()
                    notificationsAsked = true
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: notificationsAsked ? "checkmark.circle.fill" : "bell.badge")
                        .foregroundStyle(notificationsAsked ? theme.good : theme.accent)
                    Text(notificationsAsked ? L("Mitteilungen eingerichtet", "Notifications set up") : L("Mitteilungen erlauben", "Allow notifications"))
                        .foregroundStyle(theme.ink)
                    Spacer()
                }
                .font(.body.weight(.medium))
                .padding(16)
                .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(notificationsAsked)
            VStack(spacing: 10) {
                Button(L("Mit Beispielen starten", "Start with examples")) {
                    SampleData.insert(into: context)
                    onFinish()
                }
                .buttonStyle(MainButtonStyle())
                secondary(L("Kalender und Erinnerungen verbinden", "Connect Calendar and Reminders")) {
                    onFinish()
                    router.openSettings(.sync)
                }
                secondary(L("Leer starten", "Start empty"), action: onFinish)
                secondary(L("Aus Sicherung wiederherstellen", "Restore from backup")) { showRestorePicker = true }
            }
            if DataStack.isCloudSyncActive {
                Text(L("Mit iCloud erscheinen Einträge von deinen anderen Geräten von selbst.", "With iCloud, entries from your other devices appear by themselves."))
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func secondary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(theme.accent)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func restore(from url: URL) throws {
        let archive = try BackupService.readArchive(from: url)
        let plan = BackupService.restore(archive, mode: .merge, context: context)
        let count = plan.itemsToInsert.count + plan.itemsToUpdate.count
        toasts.show(L("\(AppText.entries(count)) wiederhergestellt", "\(AppText.entries(count)) restored"), systemImage: "arrow.down.doc.fill")
        onFinish()
    }
}
