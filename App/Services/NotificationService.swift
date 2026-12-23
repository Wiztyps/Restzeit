import Foundation
import RestzeitCore
import SwiftData
import UIKit
import UserNotifications

/// Plant lokale Mitteilungen (Erinnerungen, Nachhaken, Tagesübersicht).
@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private var center: UNUserNotificationCenter { .current() }

    func registerCategories() {
        let complete = UNNotificationAction(
            identifier: NotificationIDs.completeAction,
            title: L("Erledigt", "Done"),
            options: [],
            icon: UNNotificationActionIcon(systemImageName: "checkmark.circle")
        )
        let snooze = UNNotificationAction(
            identifier: NotificationIDs.snoozeAction,
            title: L("Morgen erinnern", "Remind me tomorrow"),
            options: [],
            icon: UNNotificationActionIcon(systemImageName: "clock.arrow.circlepath")
        )
        let task = UNNotificationCategory(identifier: NotificationIDs.taskCategory, actions: [complete, snooze], intentIdentifiers: [], options: [])
        let event = UNNotificationCategory(identifier: NotificationIDs.eventCategory, actions: [], intentIdentifiers: [], options: [])
        center.setNotificationCategories([task, event])
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    private func isAllowed(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: return true
        default: return false
        }
    }

    static func inputs(_ items: [CountdownItem]) -> [ReminderInputItem] {
        let hidden = AppSettings.hiddenLists
        return items.map {
            ReminderInputItem(id: $0.id, title: $0.title, schedule: $0.schedule, offsetsMinutes: $0.reminderOffsets, isHidden: hidden.hides($0))
        }
    }

    /// Gleicht die geplanten Mitteilungen mit dem Soll ab (iOS erlaubt maximal 64 – die nächsten 60
    /// werden geplant). Unverändertes bleibt stehen, das spart beim Start spürbar Zeit.
    func reschedule(_ inputs: [ReminderInputItem]) async {
        guard isAllowed(await authorizationStatus()) else {
            center.removeAllPendingNotificationRequests()
            return
        }
        let plan = ReminderPlanner.plan(
            items: inputs,
            settings: AppSettings.reminderSettings,
            now: .now,
            calendar: AppFormat.calendar,
            locale: AppFormat.locale
        )
        let wanted = Dictionary(plan.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let open = Set(inputs.filter { !$0.schedule.isCompleted }.map(\.id.uuidString))
        var unchanged = Set<String>()
        var obsolete: [String] = []
        for pending in await center.pendingNotificationRequests() {
            // „Morgen erinnern“ steht in keinem Plan und bleibt, solange der Eintrag offen ist.
            if pending.identifier.contains(".snooze."),
               let id = pending.content.userInfo[NotificationIDs.itemIDKey] as? String, open.contains(id) { continue }
            if let planned = wanted[pending.identifier], matches(pending, planned) {
                unchanged.insert(pending.identifier)
            } else {
                obsolete.append(pending.identifier)
            }
        }
        if !obsolete.isEmpty { center.removePendingNotificationRequests(withIdentifiers: obsolete) }
        for planned in plan where !unchanged.contains(planned.id) {
            try? await center.add(NotificationRequests.make(for: planned))
        }
    }

    private func matches(_ request: UNNotificationRequest, _ planned: PlannedNotification) -> Bool {
        guard request.content.title == planned.title, request.content.body == planned.body,
              let trigger = request.trigger as? UNCalendarNotificationTrigger else { return false }
        return trigger.dateComponents == NotificationRequests.dateComponents(for: planned.fireDate)
    }

    /// „Morgen erinnern“ aus einer Mitteilung.
    func snooze(itemID: UUID, title: String, body: String) async {
        let settings = AppSettings.reminderSettings
        let calendar = AppFormat.calendar
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        let fire = calendar.date(on: tomorrow, hour: settings.defaultHour, minute: settings.defaultMinute)
        let planned = PlannedNotification(
            id: "rz.\(itemID.uuidString).snooze.\(Int(fire.timeIntervalSince1970))",
            itemID: itemID,
            fireDate: fire,
            title: title,
            body: body,
            isTask: true,
            kind: .reminder
        )
        try? await center.add(NotificationRequests.make(for: planned))
    }

    /// Zahl am App-Symbol: überfällige und heute fällige Einträge. Sie zählt nur, was die Übersicht auch zeigt.
    static func badgeCount(_ items: [CountdownItem]) -> Int {
        guard AppSettings.badgeEnabled else { return 0 }
        let now = Date.now
        let calendar = AppFormat.calendar
        let hidden = AppSettings.hiddenLists
        return items.filter { item in
            guard !hidden.hides(item) else { return false }
            let state = item.schedule.state(now: now, calendar: calendar)
            return state == .overdue || (state == .today && item.kind == .task)
        }.count
    }

    func updateBadge(_ count: Int) async {
        try? await center.setBadgeCount(count)
    }
}

/// Reagiert auf Mitteilungen (auch auf Aktionen wie „Erledigt“ ohne App-Öffnung).
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let content = response.notification.request.content
        guard let idString = content.userInfo[NotificationIDs.itemIDKey] as? String,
              let itemID = UUID(uuidString: idString) else { return }
        let action = response.actionIdentifier
        let title = content.title
        let body = content.body
        await NotificationActionHandler.handle(action: action, itemID: itemID, title: title, body: body)
    }
}

@MainActor
enum NotificationActionHandler {
    static func handle(action: String, itemID: UUID, title: String, body: String) async {
        switch action {
        case NotificationIDs.completeAction:
            let context = await DataStack.open().mainContext
            if let item = ItemActions.item(with: itemID, in: context) {
                ItemActions.complete(item, in: context)
                await DerivedData.refresh(context: context)
                await MirrorService.shared.sync(context: context)
            }
        case NotificationIDs.snoozeAction:
            await NotificationService.shared.snooze(itemID: itemID, title: title, body: body)
        case UNNotificationDefaultActionIdentifier:
            AppRouter.shared.open(itemID: itemID)
        default:
            break
        }
    }
}

/// App-Delegate: Mitteilungen und Tasten aus dem Kontrollzentrum müssen schon beim Start verbunden sein.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        AppBridge.openEntryField = { AppRouter.shared.showQuickEntry(dictating: $0) }
        return true
    }
}
