import CoreSpotlight
import RestzeitCore
import SwiftData
import SwiftUI

@main
struct RestzeitApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var container: ModelContainer?

    init() {
        AppSettings.registerDefaults()
        #if DEBUG
        ScreenshotMode.prepare()
        #endif
        LanguageChoice.apply()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    if ScreenshotMode.page == .widgets {
                        WidgetStage()
                            .modelContainer(container)
                    } else {
                        RootView()
                            .modelContainer(container)
                    }
                } else {
                    // Der letzte Stand steht sofort da, während die Datenbank im Hintergrund öffnet.
                    LaunchPreview()
                }
            }
            .environment(AppRouter.shared)
            .environment(ToastCenter.shared)
            .environment(FreshItems.shared)
            .environment(MirrorService.shared)
            .environment(CalendarImportService.shared)
            // Schon hier, sonst ginge ein Antippen im Widget verloren, solange die Datenbank noch öffnet.
            .onOpenURL { AppRouter.shared.handle(url: $0) }
            // Treffer in der iPhone-Suche (`SearchIndex`)
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                guard let text = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String, let id = UUID(uuidString: text) else { return }
                AppRouter.shared.open(itemID: id)
            }
            .task {
                guard container == nil else { return }
                let opened = await DataStack.open()
                DataCoordinator.shared.start(context: opened.mainContext)
                #if DEBUG
                ScreenshotMode.fill(opened.mainContext)
                #endif
                container = opened
            }
        }
        .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
            await BackgroundRefresh.run()
        }
    }
}
