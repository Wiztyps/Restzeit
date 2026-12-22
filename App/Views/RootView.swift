import RestzeitCore
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts
    @Environment(MirrorService.self) private var mirror

    @AppStorage(SettingsKey.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = false
    @AppStorage(SharedKey.colorTheme, store: AppGroup.defaults) private var colorTheme = ThemeID.standard.rawValue
    @AppStorage(SharedKey.language, store: AppGroup.defaults) private var language = LanguageChoice.system.rawValue
    @AppStorage(SharedKey.hannahActive, store: AppGroup.defaults) private var hannahActive = false
    @AppStorage(SettingsKey.appearance, store: AppGroup.defaults) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspace = Workspace.personal.rawValue
    @AppStorage(SettingsKey.quickEntryOnLaunch, store: AppGroup.defaults) private var quickEntryOnLaunch = false

    @State private var showStartupError = DataStack.startupError != nil
    @State private var wasInBackground = true
    @State private var deletion = DeletionPrompt.shared

    private var theme: AppTheme {
        if hannahActive { return .theme(.hannahconda) }
        if workspacesEnabled && workspace == Workspace.work.rawValue { return .theme(.arbeit) }
        return .theme(raw: colorTheme)
    }

    var body: some View {
        // Vor dem Aufbau: Alle Texte entstehen in der gerade gewählten Sprache.
        let _ = LanguageChoice.apply()
        content
            // Ein Sprachwechsel baut die Oberfläche einmal neu auf, damit überall die neue Sprache steht.
            .id("\(language)-\(hannahActive)")
            .environment(\.theme, theme)
            .environment(\.locale, AppFormat.locale)
            .tint(theme.accent)
            .fontDesign(theme.fontDesign)
            .preferredColorScheme(AppearanceChoice(rawValue: appearance)?.colorScheme)
    }

    private var content: some View {
        tabs
            .overlay(alignment: .bottom) {
                ToastOverlay()
                    .padding(.bottom, 64)
            }
            .modifier(RootSheets())
            .fullScreenCover(isPresented: $hasOnboarded.isFalse) {
                OnboardingView { hasOnboarded = true }
            }
            .alert(L("Datenbank konnte nicht geöffnet werden", "Database could not be opened"), isPresented: $showStartupError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Restzeit arbeitet vorübergehend mit einem leeren Zwischenspeicher. Deine Daten wurden nicht gelöscht. Starte die App neu oder stelle eine Sicherung wieder her.",
                       "Restzeit is temporarily using empty storage. Your data has not been deleted. Restart the app or restore a backup.")
                     + "\n\n" + (DataStack.startupError ?? ""))
            }
            .modifier(DeletionDialog(prompt: deletion))
            .modifier(MassDeletionDialog())
            .onChange(of: scenePhase, initial: true) { _, phase in
                switch phase {
                case .active: becameActive()
                case .background:
                    wasInBackground = true
                    DataCoordinator.shared.enterBackground()
                default: break
                }
            }
            .onChange(of: router.selectedTab) { FreshItems.shared.settle() }
            // Widgets übernehmen die neuen Farben. Das App-Symbol folgt beim Verlassen der Seite „Darstellung“.
            .onChange(of: colorTheme) { DataCoordinator.shared.dataChanged() }
            .onChange(of: hannahActive) { _, isActive in
                AppIconService.hannahChanged(isActive: isActive)
                DataCoordinator.shared.dataChanged()
            }
    }

    @ViewBuilder
    private var tabs: some View {
        @Bindable var router = router
        if hannahActive {
            HannahTabs(selection: $router.selectedTab)
        } else {
            TabView(selection: $router.selectedTab) {
                Tab(L("Übersicht", "Overview"), systemImage: "hourglass", value: TabID.overview) {
                    OverviewScreen()
                }
                Tab(L("Kalender", "Calendar"), systemImage: "calendar", value: TabID.calendar) {
                    CalendarScreen()
                }
                Tab(L("Statistik", "Statistics"), systemImage: "chart.bar.xaxis", value: TabID.statistics) {
                    StatisticsScreen()
                }
                Tab(L("Einstellungen", "Settings"), systemImage: "gearshape", value: TabID.settings) {
                    SettingsScreen()
                }
            }
        }
    }

    private func becameActive() {
        LanguageChoice.apply()
        DataCoordinator.shared.activate(toasts: toasts)
        guard wasInBackground else { return }
        wasInBackground = false
        NotificationService.shared.registerCategories()
        // Nur beim echten Öffnen, nicht nach jedem Blick ins Kontrollzentrum – und nie vor eine offene Ansicht.
        if quickEntryOnLaunch && hasOnboarded && router.quickEntry == nil && router.newItem == nil
            && router.incomingFile == nil && router.overviewPath.isEmpty && router.selectedTab == .overview {
            router.quickEntry = QuickEntryRequest()
        }
    }
}

/// Blätter, die von überall geöffnet werden.
private struct RootSheets: ViewModifier {
    @Environment(AppRouter.self) private var router

    func body(content: Content) -> some View {
        @Bindable var router = router
        content
            .sheet(item: $router.quickEntry) { QuickEntrySheet(request: $0) }
            .sheet(item: $router.newItem) { ItemEditorView(request: $0) }
            .sheet(isPresented: $router.showingImport) { ImportHubView() }
            .sheet(item: $router.incomingFile) { file in
                NavigationStack {
                    ICSImportView(finish: { router.incomingFile = nil }, initialFileURL: file.url)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(L("Schließen", "Close")) { router.incomingFile = nil }
                            }
                        }
                }
            }
    }
}

/// Rückfrage beim Löschen verknüpfter Einträge.
private struct DeletionDialog: ViewModifier {
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts
    @Bindable var prompt: DeletionPrompt

    func body(content: Content) -> some View {
        content.confirmationDialog(
            L("„\(prompt.item?.title ?? "")“ löschen?", "Delete “\(prompt.item?.title ?? "")”?"),
            isPresented: $prompt.isPresented,
            titleVisibility: .visible,
            presenting: prompt.item
        ) { item in
            let place = MirrorKey.kind(of: item.sourceIdentifier) == .reminder
                ? L("Auch in Erinnerungen löschen", "Also delete in Reminders")
                : L("Auch im Kalender löschen", "Also delete in Calendar")
            Button(place, role: .destructive) { delete(item, everywhere: true) }
            Button(L("Nur in Restzeit löschen", "Delete in Restzeit only")) { delete(item, everywhere: false) }
        } message: { _ in
            Text(L("Dieser Eintrag ist mit einem Eintrag in deinem Kalender oder deinen Erinnerungen verknüpft.",
                   "This entry is linked to one in your calendar or reminders."))
        }
    }

    private func delete(_ item: CountdownItem, everywhere: Bool) {
        prompt.item = nil
        ItemFeedback.deleteNow(item, alsoInCalendar: everywhere, context: context, toasts: toasts)
    }
}

/// Schutz vor versehentlichen Massenlöschungen, z. B. wenn in iOS ein Konto abgemeldet wurde.
private struct MassDeletionDialog: ViewModifier {
    @Environment(\.modelContext) private var context
    @Environment(MirrorService.self) private var mirror

    func body(content: Content) -> some View {
        @Bindable var mirror = mirror
        content.alert(
            L("\(mirror.heldDeletions) Einträge fehlen im Kalender", "\(mirror.heldDeletions) entries are missing from your calendar"),
            isPresented: $mirror.asksAboutDeletions
        ) {
            Button(L("Auch hier löschen", "Delete here too"), role: .destructive) {
                Task { await mirror.resolveHeldDeletions(delete: true, context: context) }
            }
            Button(L("In Restzeit behalten", "Keep in Restzeit"), role: .cancel) {
                Task { await mirror.resolveHeldDeletions(delete: false, context: context) }
            }
        } message: {
            Text(L("Sie wurden in Kalender oder Erinnerungen gelöscht. Sollen sie auch in Restzeit verschwinden?",
                   "They were deleted in Calendar or Reminders. Should they disappear from Restzeit as well?"))
        }
    }
}

private extension Bool {
    /// Für Bindungen, die das Gegenteil brauchen: `$hasOnboarded.isFalse`.
    var isFalse: Bool {
        get { !self }
        set { self = !newValue }
    }
}
