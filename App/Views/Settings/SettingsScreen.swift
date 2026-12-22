import RestzeitCore
import SwiftData
import SwiftUI

struct SettingsScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Environment(MirrorService.self) private var mirror
    @Query private var items: [CountdownItem]

    @AppStorage(SharedKey.language, store: AppGroup.defaults) private var language = LanguageChoice.system.rawValue
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    @AppStorage(SettingsKey.hannahUnlocked, store: AppGroup.defaults) private var hannahUnlocked = false

    @State private var showRemoveSamples = false

    private var hasSamples: Bool {
        items.contains { ($0.sourceIdentifier ?? "").hasPrefix(SampleData.sourcePrefix) }
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.settingsPath) {
            Form {
                Group {
                    if hannahUnlocked {
                        Section {
                            Toggle(isOn: $hannahActive.animation()) {
                                SettingsLabel(HannahInfo.name, symbol: "sparkles", detail: L("Spielmodus mit Punkten und Belohnungen", "Playful mode with points and rewards"))
                            }
                            if hannahActive {
                                link(.rewardRules, L("Punkteregeln", "Point rules"), "star.circle", L("Punkte pro Aufgabe und für Serien", "Points per task and for streaks"))
                            }
                        }
                    }
                    Section {
                        link(.appearance, L("Darstellung", "Appearance"), "paintpalette",
                             L("Farbthema, hell und dunkel, Startansicht", "Color theme, light and dark, start view"))
                        link(.sync, L("Kalender und Erinnerungen", "Calendar and Reminders"), "arrow.triangle.2.circlepath",
                             mirror.isAutomatic ? L("Automatisch verbunden", "Connected automatically")
                                 : L("In beide Richtungen abgleichen", "Keep in sync both ways"))
                        link(.lists, L("Listen", "Lists"), "folder", nil)
                        link(.notifications, L("Mitteilungen", "Notifications"), "bell", nil)
                    }
                    Section {
                        link(.backup, L("Sicherung und iCloud", "Backup and iCloud"), "externaldrive", nil)
                        Button {
                            router.showingImport = true
                        } label: {
                            SettingsLabel(L("Importieren", "Import"), symbol: "square.and.arrow.down",
                                          detail: L("Einmalig aus Kalendern, Erinnerungen oder einer Datei", "Once, from calendars, reminders or a file"))
                        }
                        Picker(selection: $language) {
                            ForEach(LanguageChoice.allCases) { Text($0.title).tag($0.rawValue) }
                        } label: {
                            SettingsLabel(L("Sprache", "Language"), symbol: "globe")
                        }
                    }
                    Section {
                        if hannahActive { link(.statistics, L("Statistik", "Statistics"), "chart.bar", nil) }
                        link(.widgets, "Widgets", "square.grid.2x2", nil)
                        link(.about, L("Über \(AppInfo.name)", "About \(AppInfo.name)"), "info.circle", nil)
                    }
                    if hasSamples {
                        Section {
                            Button(L("Beispiele entfernen", "Remove examples"), role: .destructive) { showRemoveSamples = true }
                        }
                    }
                }
                .themedRows()
            }
            .themedList()
            .navigationTitle(hannahActive ? L("Mehr", "More") : L("Einstellungen", "Settings"))
            .navigationDestination(for: SettingsRoute.self) { destination($0) }
            .onChange(of: language) { DataCoordinator.shared.dataChanged() }
            .confirmationDialog(L("Beispiele entfernen?", "Remove examples?"), isPresented: $showRemoveSamples, titleVisibility: .visible) {
                Button(L("Entfernen", "Remove"), role: .destructive) {
                    SampleData.remove(from: context)
                    toasts.show(L("Beispiele entfernt", "Examples removed"), systemImage: "trash.fill")
                }
            } message: {
                Text(L("Selbst angelegte Einträge und die Listen bleiben erhalten.", "Your own entries and the lists are kept."))
            }
        }
    }

    private func link(_ route: SettingsRoute, _ title: String, _ symbol: String, _ detail: String?) -> some View {
        NavigationLink(value: route) {
            SettingsLabel(title, symbol: symbol, detail: detail)
        }
    }

    @ViewBuilder
    private func destination(_ route: SettingsRoute) -> some View {
        switch route {
        case .appearance: AppearanceView()
        case .sync: SyncView()
        case .lists: CategoriesView()
        case .notifications: ReminderSettingsView()
        case .backup: BackupView()
        case .widgets: WidgetHelpView()
        case .about: AboutView()
        case .statistics: StatisticsContent()
        case .rewardRules: RewardRulesView()
        case .listFilter: ListFilterView()
        }
    }
}

/// Zeile mit Symbol, Titel und kurzer Erklärung.
struct SettingsLabel: View {
    @Environment(\.theme) private var theme
    let title: String
    let symbol: String
    let detail: String?

    init(_ title: String, symbol: String, detail: String? = nil) {
        self.title = title
        self.symbol = symbol
        self.detail = detail
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(theme.accent)
                .frame(width: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .foregroundStyle(theme.ink)
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(theme.ink2)
                }
            }
        }
    }
}
