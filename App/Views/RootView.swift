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
    @AppStorage(SharedKey.hannahColor, store: AppGroup.defaults) private var hannahColor = ThemeID.hannahconda.rawValue
    @AppStorage(SettingsKey.appearance, store: AppGroup.defaults) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(SettingsKey.workspacesEnabled, store: AppGroup.defaults) private var workspacesEnabled = false
    @AppStorage(SettingsKey.workspace, store: AppGroup.defaults) private var workspace = Workspace.personal.rawValue
    @AppStorage(SettingsKey.countsWorkdays, store: AppGroup.defaults) private var countsWorkdays = false
    @AppStorage(SettingsKey.holidayRegion, store: AppGroup.defaults) private var holidayRegion = ""
    @AppStorage(SettingsKey.quickEntryOnLaunch, store: AppGroup.defaults) private var quickEntryOnLaunch = false
    @AppStorage(SettingsKey.connectOffered, store: AppGroup.defaults) private var connectOffered = false
    @AppStorage(SettingsKey.newsSeen, store: AppGroup.defaults) private var newsSeen = ""

    @State private var showStartupError = DataStack.startupError != nil
    @State private var wasInBackground = true
    @State private var deletion = DeletionPrompt.shared

    private var theme: AppTheme {
        if hannahActive { return .playful(raw: hannahColor) }
        if workspacesEnabled && workspace == Workspace.work.rawValue { return .theme(.arbeit) }
        return .theme(raw: colorTheme)
    }

    /// Wie `AppSettings.workdays`, aber so, dass die Oberfläche einer Änderung sofort folgt.
    private var workdays: HolidayRegion? {
        workspacesEnabled && !hannahActive && countsWorkdays ? AppSettings.holidayRegion(raw: holidayRegion) : nil
    }

    var body: some View {
        // Vor dem Aufbau: Alle Texte entstehen in der gerade gewählten Sprache.
        let _ = LanguageChoice.apply()
        content
            // Ein Sprachwechsel baut die Oberfläche einmal neu auf, damit überall die neue Sprache steht.
            .id("\(language)-\(hannahActive)")
            .environment(\.theme, theme)
            .environment(\.workdays, workdays)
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
                OnboardingView {
                    // Wer neu anfängt, hat gerade die Einführung gesehen. Für ihn ist nichts „neu“.
                    newsSeen = News.version
                    hasOnboarded = true
                }
            }
            .alert(L("Datenbank konnte nicht geöffnet werden", "Database could not be opened"), isPresented: $showStartupError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(L("Die App arbeitet vorübergehend mit einem leeren Zwischenspeicher. Deine Daten wurden nicht gelöscht. Starte die App neu oder stelle eine Sicherung wieder her.",
                       "The app is temporarily using empty storage. Your data has not been deleted. Restart the app or restore a backup.")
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
            .onChange(of: hannahColor) { DataCoordinator.shared.dataChanged() }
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
                Tab(L("Übersicht", "Overview"), systemImage: "checklist", value: TabID.overview) {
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
        Task { await FocusSwitch.refresh() }
        guard wasInBackground else { return }
        wasInBackground = false
        NotificationService.shared.registerCategories()
        // Nur beim echten Öffnen, nicht nach jedem Blick ins Kontrollzentrum – und nie vor eine offene Ansicht.
        guard hasOnboarded && router.isIdle else { return }
        if newsSeen != News.version {
            router.showingNews = true
        } else if !connectOffered && !mirror.isConfigured {
            router.showingConnectOffer = true
        } else if quickEntryOnLaunch {
            router.quickEntry = QuickEntryRequest()
        }
    }
}

/// Blätter, die von überall geöffnet werden.
private struct RootSheets: ViewModifier {
    @Environment(AppRouter.self) private var router
    @Environment(MirrorService.self) private var mirror
    @AppStorage(SettingsKey.connectOffered, store: AppGroup.defaults) private var connectOffered = false

    func body(content: Content) -> some View {
        @Bindable var router = router
        content
            .sheet(item: $router.quickEntry) { QuickEntrySheet(request: $0) }
            .sheet(item: $router.newItem) { ItemEditorView(request: $0) }
            .sheet(item: $router.postponing) { PostponeSheet(item: $0) }
            .sheet(isPresented: $router.showingImport) { ImportHubView() }
            .sheet(isPresented: $router.showingNews, onDismiss: offerConnection) { NewsView(buttonTitle: L("Weiter", "Continue")) }
            .sheet(isPresented: $router.showingConnectOffer) { ConnectOffer() }
            .sheet(isPresented: $router.showingHannahReveal) { HannahReveal() }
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

    /// Auf die Neuigkeiten folgt das Angebot zum Verbinden, außer es ist schon etwas anderes offen.
    private func offerConnection() {
        if !connectOffered && !mirror.isConfigured && router.isIdle { router.showingConnectOffer = true }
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
            Button(L("Nur in \(AppInfo.name) löschen", "Delete in \(AppInfo.name) only")) { delete(item, everywhere: false) }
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
            Button(L("In \(AppInfo.name) behalten", "Keep in \(AppInfo.name)"), role: .cancel) {
                Task { await mirror.resolveHeldDeletions(delete: false, context: context) }
            }
        } message: {
            Text(L("Sie wurden in Kalender oder Erinnerungen gelöscht. Sollen sie auch in \(AppInfo.name) verschwinden?",
                   "They were deleted in Calendar or Reminders. Should they disappear from \(AppInfo.name) as well?"))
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
