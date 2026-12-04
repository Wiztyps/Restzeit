import Foundation
import RestzeitCore
import SwiftData
import UIKit
import UserNotifications

/// Kennungen für Mitteilungen (nicht an einen Actor gebunden).
enum NotificationIDs {
    static let taskCategory = "RZ_TASK"
    static let eventCategory = "RZ_EVENT"
    static let completeAction = "RZ_COMPLETE"
    static let snoozeAction = "RZ_SNOOZE"
    static let itemIDKey = "itemID"
}

/// Plant lokale Mitteilungen (Erinnerungen, Nachhaken, Tagesübersicht).
@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private var center: UNUserNotificationCenter { .current() }

    func registerCategories() {
        let complete = UNNotificationAction(
            identifier: NotificationIDs.completeAction,
            title: "Erledigt",
            options: [],
            icon: UNNotificationActionIcon(systemImageName: "checkmark.circle")
        )
        let snooze = UNNotificationAction(
            identifier: NotificationIDs.snoozeAction,
            title: "Morgen erinnern",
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

    /// Plant alle Mitteilungen neu (iOS erlaubt maximal 64 – die nächsten 60 werden geplant).
    func reschedule(items: [CountdownItem]) async {
        guard isAllowed(await authorizationStatus()) else {
            center.removeAllPendingNotificationRequests()
            return
        }
        let inputs = items.map {
            ReminderInputItem(id: $0.id, title: $0.title, schedule: $0.schedule, offsetsMinutes: $0.reminderOffsets)
        }
        let plan = ReminderPlanner.plan(
            items: inputs,
            settings: AppSettings.reminderSettings,
            now: .now,
            calendar: AppFormat.calendar,
            locale: AppFormat.locale
        )
        center.removeAllPendingNotificationRequests()
        for planned in plan {
            try? await center.add(request(for: planned))
        }
    }

    private func request(for planned: PlannedNotification) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = planned.title
        content.body = planned.body
        content.sound = .default
        content.categoryIdentifier = planned.isTask && planned.kind != .summary
            ? NotificationIDs.taskCategory
            : NotificationIDs.eventCategory
        if let itemID = planned.itemID {
            content.userInfo = [NotificationIDs.itemIDKey: itemID.uuidString]
            content.threadIdentifier = itemID.uuidString
        } else {
            content.threadIdentifier = "summary"
        }
        let components = AppFormat.calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: planned.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: planned.id, content: content, trigger: trigger)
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
        try? await center.add(request(for: planned))
    }

    /// Zahl am App-Symbol: überfällige und heute fällige Einträge.
    func updateBadge(items: [CountdownItem]) async {
        guard AppSettings.badgeEnabled else {
            try? await center.setBadgeCount(0)
            return
        }
        let now = Date.now
        let calendar = AppFormat.calendar
        let count = items.filter { item in
            let state = item.schedule.state(now: now, calendar: calendar)
            return state == .overdue || (state == .today && item.kind == .task)
        }.count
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
        let context = DataStack.shared.mainContext
        switch action {
        case NotificationIDs.completeAction:
            let targetID = itemID
            let descriptor = FetchDescriptor<CountdownItem>(predicate: #Predicate { $0.id == targetID })
            if let item = try? context.fetch(descriptor).first {
                ItemActions.complete(item, in: context)
                await DerivedData.refresh(context: context)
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

/// App-Delegate: Mitteilungen müssen schon beim Start verbunden sein.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        NotificationService.shared.registerCategories()
        BackgroundRefresh.schedule()
        return true
    }
}
