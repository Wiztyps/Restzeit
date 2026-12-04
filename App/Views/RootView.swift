import Combine
import RestzeitCore
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router
    @Environment(ToastCenter.self) private var toasts

    @Query private var items: [CountdownItem]
    @Query private var categories: [ItemCategory]

    @AppStorage(SettingsKey.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = false
    @State private var showStartupError = DataStack.startupError != nil

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab("Übersicht", systemImage: "hourglass", value: TabID.overview) {
                OverviewScreen()
            }
            Tab("Kalender", systemImage: "calendar", value: TabID.calendar) {
                CalendarScreen()
            }
            Tab("Statistik", systemImage: "chart.bar.xaxis", value: TabID.statistics) {
                StatisticsScreen()
            }
            Tab("Einstellungen", systemImage: "gearshape", value: TabID.settings) {
                SettingsScreen()
            }
        }
        .tint(Color.brand)
        .overlay(alignment: .bottom) {
            ToastOverlay()
                .padding(.bottom, 58)
        }
        .sheet(isPresented: $router.showingNewItem) {
            ItemEditorView(item: nil)
        }
        .sheet(isPresented: $router.showingImport) {
            ImportHubView()
        }
        .sheet(item: $router.incomingFile) { file in
            NavigationStack {
                ICSImportView(finish: { router.incomingFile = nil }, initialFileURL: file.url)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Schließen") { router.incomingFile = nil }
                        }
                    }
            }
        }
        .fullScreenCover(isPresented: Binding(get: { !hasOnboarded }, set: { hasOnboarded = !$0 })) {
            OnboardingView {
                hasOnboarded = true
            }
        }
        .alert("Datenbank konnte nicht geöffnet werden", isPresented: $showStartupError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Restzeit arbeitet vorübergehend mit einem leeren Zwischenspeicher. Deine Daten wurden nicht gelöscht. Starte die App neu oder stelle eine Sicherung wieder her.\n\n\(DataStack.startupError ?? "")")
        }
        .onOpenURL { url in
            router.handle(url: url)
        }
        .task(id: dataSignature) {
            // Kurz warten, damit mehrere Änderungen gebündelt werden.
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            await DerivedData.refresh(context: context)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                becameActive()
            case .background:
                BackgroundRefresh.schedule()
                _ = try? AutoBackup.runIfDue(context: context)
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .restzeitPendingActionsChanged)) { _ in
            if ItemActions.applyPendingActions(in: context) > 0 {
                Task { await DerivedData.refresh(context: context) }
            }
        }
        .onAppear {
            becameActive()
        }
    }

    private func becameActive() {
        let applied = ItemActions.applyPendingActions(in: context)
        Maintenance.removeDuplicates(in: context)
        if applied > 0 {
            toasts.show(applied == 1 ? "1 Aktion aus dem Widget übernommen" : "\(applied) Aktionen aus dem Widget übernommen", systemImage: "checkmark.circle.fill")
        }
        Task { await DerivedData.refresh(context: context) }
        do {
            try AutoBackup.runIfDue(context: context)
        } catch {
            print("Automatische Sicherung fehlgeschlagen: \(error.localizedDescription)")
        }
    }

    /// Ändert sich, sobald sich etwas an Einträgen oder Kategorien ändert (auch durch iCloud).
    private var dataSignature: Int {
        var hasher = Hasher()
        hasher.combine(items.count)
        for item in items {
            hasher.combine(item.id)
            hasher.combine(item.updatedAt)
            hasher.combine(item.dueDate)
            hasher.combine(item.isCompleted)
            hasher.combine(item.isPinned)
            hasher.combine(item.title)
            hasher.combine(item.symbolName)
            hasher.combine(item.colorHex)
            hasher.combine(item.reminderOffsets)
            hasher.combine(item.category?.id)
        }
        hasher.combine(categories.count)
        for category in categories {
            hasher.combine(category.id)
            hasher.combine(category.name)
            hasher.combine(category.colorHex)
            hasher.combine(category.symbolName)
            hasher.combine(category.sortOrder)
        }
        return hasher.finalize()
    }
}
