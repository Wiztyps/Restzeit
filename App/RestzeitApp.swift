import SwiftData
import SwiftUI

@main
struct RestzeitApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var router = AppRouter.shared
    @State private var toasts = ToastCenter.shared
    @State private var calendarService = CalendarImportService()

    init() {
        AppSettings.registerDefaults()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .environment(toasts)
                .environment(calendarService)
                .environment(\.locale, AppFormat.locale)
        }
        .modelContainer(DataStack.shared)
        .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
            await BackgroundRefresh.run()
        }
    }
}
