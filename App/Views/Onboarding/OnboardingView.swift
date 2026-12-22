import RestzeitCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Erster Start: vier Seiten zeigen, was die App kann, danach werden Kalender und Mitteilungen eingerichtet.
struct OnboardingView: View {
    let onFinish: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Environment(MirrorService.self) private var mirror
    @AppStorage(SettingsKey.connectOffered, store: AppGroup.defaults) private var connectOffered = false
    @State private var page = IntroPage.welcome
    @State private var showsStart = false
    @State private var showRestorePicker = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var notificationsAsked = false
    @State private var isConnecting = false
    @State private var wasDenied = false

    var body: some View {
        ZStack {
            if showsStart {
                start.transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                IntroPager(page: $page, finishTitle: L("Weiter", "Continue")) {
                    withAnimation { showsStart = true }
                }
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .background(theme.page.ignoresSafeArea())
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

    private var start: some View {
        VStack(spacing: 0) {
            HStack {
                Button(L("Zurück", "Back")) { withAnimation { showsStart = false } }
                    .foregroundStyle(theme.accent)
                    .frame(minHeight: 44)
                Spacer()
            }
            .padding(.horizontal, 20)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("Gleich geht es los", "Almost ready"))
                        .font(.title.weight(.bold))
                        .foregroundStyle(theme.ink)
                        .padding(.horizontal, 6)
                        .accessibilityAddTraits(.isHeader)
                    Text(L("Beides lässt sich später in den Einstellungen ändern.", "You can change both later in Settings."))
                        .foregroundStyle(theme.ink2)
                        .padding(.horizontal, 6)
                        .padding(.top, -3)
                        .padding(.bottom, 8)
                    setupRow(
                        "arrow.triangle.2.circlepath", isDone: mirror.isConfigured, isBusy: isConnecting,
                        title: mirror.isConfigured ? L("Kalender und Erinnerungen verbunden", "Calendar and Reminders connected")
                            : L("Mit Kalender und Erinnerungen verbinden", "Connect to Calendar and Reminders"),
                        detail: L("Einträge erscheinen auf beiden Seiten von selbst.", "Entries appear on both sides by themselves."),
                        action: connect
                    )
                    if wasDenied { MissingAccess().padding(.horizontal, 6) }
                    setupRow(
                        "bell.badge", isDone: notificationsAsked, isBusy: false,
                        title: notificationsAsked ? L("Mitteilungen eingerichtet", "Notifications set up") : L("Mitteilungen einschalten", "Turn on notifications"),
                        detail: L("Rechtzeitig vor Terminen und wenn etwas überfällig ist.", "In good time before dates and when something is overdue.")
                    ) {
                        Task {
                            await NotificationService.shared.requestAuthorization()
                            notificationsAsked = true
                        }
                    }
                    if DataStack.isCloudSyncActive {
                        Text(L("Mit iCloud erscheinen Einträge von deinen anderen Geräten von selbst.", "With iCloud, entries from your other devices appear by themselves."))
                            .font(.footnote)
                            .foregroundStyle(theme.ink2)
                            .padding(.horizontal, 6)
                            .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 2) {
                Button(L("Loslegen", "Get started"), action: finish)
                    .buttonStyle(MainButtonStyle())
                    .padding(.bottom, 4)
                secondary(L("Mit Beispielen starten", "Start with examples")) {
                    SampleData.insert(into: context)
                    finish()
                }
                secondary(L("Aus Sicherung wiederherstellen", "Restore from backup")) { showRestorePicker = true }
            }
            .disabled(isConnecting)
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .frame(maxWidth: 520)
        }
        .background(theme.page.ignoresSafeArea())
    }

    private func setupRow(
        _ symbol: String, isDone: Bool, isBusy: Bool, title: String, detail: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: isDone ? "checkmark.circle.fill" : symbol)
                    .font(.title3)
                    .foregroundStyle(isDone ? theme.good : theme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.semibold)).foregroundStyle(theme.ink)
                    Text(detail).font(.footnote).foregroundStyle(theme.ink2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if isBusy { ProgressView() }
            }
            .padding(16)
            .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDone || isBusy)
    }

    private func connect() {
        isConnecting = true
        Task {
            wasDenied = !(await mirror.connectEverything(context: context))
            isConnecting = false
        }
    }

    /// Wer hier nicht verbindet, wird nicht gleich noch einmal gefragt.
    private func finish() {
        connectOffered = true
        onFinish()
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
        finish()
    }
}
