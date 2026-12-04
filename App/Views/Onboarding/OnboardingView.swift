import RestzeitCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Erster Start: kurze Einführung, Mitteilungen, Start mit Beispielen oder aus einer Sicherung.
struct OnboardingView: View {
    let onFinish: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts
    @State private var page = 0
    @State private var showRestorePicker = false
    @State private var errorMessage: String?
    @State private var notificationsAsked = false

    private var lastPage: Int { 3 }

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                OnboardingPage(
                    symbol: "hourglass",
                    title: "Willkommen bei Restzeit",
                    text: "Sieh auf einen Blick, wie viel Zeit bis zu deinen Terminen, Fristen und Aufgaben bleibt."
                )
                .tag(0)
                OnboardingPage(
                    symbol: "checklist",
                    title: "Nichts geht verloren",
                    text: "Was du nicht rechtzeitig schaffst, bleibt offen, bis du es erledigst. Wiederkehrende Aufgaben starten danach neu – zum Beispiel „6 Monate nach Erledigung“."
                )
                .tag(1)
                OnboardingPage(
                    symbol: "square.grid.2x2",
                    title: "Widgets & Kalender",
                    text: "Behalte Countdowns auf dem Home- und Sperrbildschirm im Blick und übernimm Termine aus Apple-, Google- oder Outlook-Kalendern."
                )
                .tag(2)
                startPage
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            if page < lastPage {
                Button {
                    withAnimation { page += 1 }
                } label: {
                    Text("Weiter")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .fileImporter(isPresented: $showRestorePicker, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                restore(from: url)
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .alert("Wiederherstellung fehlgeschlagen", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var startPage: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "sparkles")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.top, 40)
                Text("Los geht's")
                    .font(.largeTitle.weight(.bold))

                Button {
                    Task {
                        await NotificationService.shared.requestAuthorization()
                        notificationsAsked = true
                    }
                } label: {
                    Label(notificationsAsked ? "Mitteilungen eingerichtet" : "Erinnerungen erlauben",
                          systemImage: notificationsAsked ? "checkmark.circle.fill" : "bell.badge.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(notificationsAsked)

                VStack(spacing: 12) {
                    Button {
                        SampleData.insert(into: context)
                        onFinish()
                    } label: {
                        Text("Mit Beispielen starten")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        onFinish()
                    } label: {
                        Text("Leer starten")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        showRestorePicker = true
                    } label: {
                        Label("Aus Sicherung wiederherstellen …", systemImage: "arrow.down.doc")
                            .font(.subheadline)
                    }
                    .padding(.top, 4)
                }

                if DataStack.isCloudSyncActive {
                    Text("Mit iCloud erscheinen Einträge von deinen anderen Geräten automatisch.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 60)
        }
    }

    private func restore(from url: URL) {
        do {
            let archive = try BackupService.readArchive(from: url)
            let plan = BackupService.restore(archive, mode: .merge, context: context)
            Task { await DerivedData.refresh(context: context) }
            let count = plan.itemsToInsert.count + plan.itemsToUpdate.count
            toasts.show(count == 1 ? "1 Eintrag wiederhergestellt" : "\(count) Einträge wiederhergestellt", systemImage: "arrow.down.doc.fill")
            onFinish()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct OnboardingPage: View {
    let symbol: String
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            ItemIcon(symbol: symbol, colorHex: ColorPalette.brandHex, size: 110)
            Text(title)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}
