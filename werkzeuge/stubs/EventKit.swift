import Foundation
import CoreGraphics
public enum EKAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, fullAccess, writeOnly }
public enum EKEntityType: UInt, Sendable { case event, reminder }
public enum EKSpan: Int, Sendable { case thisEvent, futureEvents }
public enum EKCalendarType: Int, Sendable { case local, calDAV, exchange, subscription, birthday }
public enum EKSourceType: Int, Sendable { case local, exchange, calDAV, mobileMe, subscribed, birthdays }
extension Notification.Name { public static let EKEventStoreChanged = Notification.Name("x") }
open class EKObject: NSObject {}
public class EKSource: EKObject { public var sourceIdentifier: String { "" }; public var title: String { "" }; public var sourceType: EKSourceType { .local } }
public class EKCalendar: EKObject { public convenience init(for: EKEntityType, eventStore: EKEventStore) { self.init() }; public var source: EKSource!; public var calendarIdentifier: String { "" }; public var title: String = ""; public var type: EKCalendarType { .local }; public var allowsContentModifications: Bool { true }; public var isSubscribed: Bool { false }; public var isImmutable: Bool { false }; public var cgColor: CGColor!; public var allowedEntityTypes: EKEntityMask { [] } }
public struct EKEntityMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let event = EKEntityMask(rawValue: 1), reminder = EKEntityMask(rawValue: 2) }
public class EKCalendarItem: EKObject { public var calendar: EKCalendar!; public var title: String!; public var location: String?; public var notes: String?; public var url: URL?; public var lastModifiedDate: Date? { nil }; public var creationDate: Date? { nil }; public var timeZone: TimeZone?; public var calendarItemIdentifier: String { "" }; public var calendarItemExternalIdentifier: String! { "" }; public var hasRecurrenceRules: Bool { false }; public var recurrenceRules: [EKRecurrenceRule]?; public var hasAlarms: Bool { false }; public var hasAttendees: Bool { false }; public var hasNotes: Bool { false }; public var alarms: [EKAlarm]?; public func addAlarm(_ a: EKAlarm) {}; public func removeAlarm(_ a: EKAlarm) {}; public func addRecurrenceRule(_ r: EKRecurrenceRule) {}; public func removeRecurrenceRule(_ r: EKRecurrenceRule) {} }
public class EKParticipant: EKObject { public var isCurrentUser: Bool { true }; public var name: String? { nil } }
public enum EKEventStatus: Int, Sendable { case none, confirmed, tentative, canceled }
public class EKEvent: EKCalendarItem { public convenience init(eventStore: EKEventStore) { self.init() }; public var eventIdentifier: String! { "" }; public var isAllDay: Bool = false; public var startDate: Date! ; public var endDate: Date!; public var isDetached: Bool { false }; public var occurrenceDate: Date! { nil }; public var status: EKEventStatus { .none }; public var organizer: EKParticipant? { nil }; public func refresh() -> Bool { true }; public func compareStartDate(with: EKEvent) -> ComparisonResult { .orderedSame } }
public class EKReminder: EKCalendarItem { public convenience init(eventStore: EKEventStore) { self.init() }; public var startDateComponents: DateComponents?; public var dueDateComponents: DateComponents?; public var isCompleted: Bool = false; public var completionDate: Date?; public var priority: Int = 0 }
public class EKAlarm: EKObject { public convenience init(relativeOffset: TimeInterval) { self.init() }; public convenience init(absoluteDate: Date) { self.init() }; public var relativeOffset: TimeInterval = 0; public var absoluteDate: Date? }
public enum EKRecurrenceFrequency: Int, Sendable { case daily, weekly, monthly, yearly }
public class EKRecurrenceEnd: NSObject { public convenience init(end: Date) { self.init() }; public convenience init(occurrenceCount: Int) { self.init() }; public var endDate: Date? { nil }; public var occurrenceCount: Int { 0 } }
public enum EKWeekday: Int, Sendable { case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday }
public class EKRecurrenceDayOfWeek: NSObject { public convenience init(_ d: EKWeekday) { self.init() }; public convenience init(_ d: EKWeekday, weekNumber: Int) { self.init() }; public var dayOfTheWeek: EKWeekday { .sunday }; public var weekNumber: Int { 0 } }
public class EKRecurrenceRule: EKObject { public convenience init(recurrenceWith: EKRecurrenceFrequency, interval: Int, end: EKRecurrenceEnd?) { self.init() }
    public convenience init(recurrenceWith: EKRecurrenceFrequency, interval: Int, daysOfTheWeek: [EKRecurrenceDayOfWeek]?, daysOfTheMonth: [NSNumber]?, monthsOfTheYear: [NSNumber]?, weeksOfTheYear: [NSNumber]?, daysOfTheYear: [NSNumber]?, setPositions: [NSNumber]?, end: EKRecurrenceEnd?) { self.init() }
    public var frequency: EKRecurrenceFrequency { .daily }; public var interval: Int { 1 }; public var recurrenceEnd: EKRecurrenceEnd?; public var daysOfTheWeek: [EKRecurrenceDayOfWeek]? { nil }; public var daysOfTheMonth: [NSNumber]? { nil }; public var monthsOfTheYear: [NSNumber]? { nil }; public var setPositions: [NSNumber]? { nil }; public var daysOfTheYear: [NSNumber]? { nil }; public var weeksOfTheYear: [NSNumber]? { nil } }
public class EKEventStore: NSObject, @unchecked Sendable {
    public override init() {}
    public class func authorizationStatus(for: EKEntityType) -> EKAuthorizationStatus { .notDetermined }
    public func requestFullAccessToEvents() async throws -> Bool { false }; public func requestFullAccessToReminders() async throws -> Bool { false }; public func requestWriteOnlyAccessToEvents() async throws -> Bool { false }
    public func source(withIdentifier: String) -> EKSource? { nil }; public func calendars(for: EKEntityType) -> [EKCalendar] { [] }; public func calendar(withIdentifier: String) -> EKCalendar? { nil }
    public var defaultCalendarForNewEvents: EKCalendar? { nil }; public func defaultCalendarForNewReminders() -> EKCalendar? { nil }; public var sources: [EKSource] { [] }
    public func predicateForEvents(withStart: Date, end: Date, calendars: [EKCalendar]?) -> NSPredicate { fatalError() }
    public func events(matching: NSPredicate) -> [EKEvent] { [] }
    public func predicateForReminders(in: [EKCalendar]?) -> NSPredicate { fatalError() }
    public func predicateForIncompleteReminders(withDueDateStarting: Date?, ending: Date?, calendars: [EKCalendar]?) -> NSPredicate { fatalError() }
    public func predicateForCompletedReminders(withCompletionDateStarting: Date?, ending: Date?, calendars: [EKCalendar]?) -> NSPredicate { fatalError() }
    @discardableResult public func fetchReminders(matching: NSPredicate, completion: @escaping ([EKReminder]?) -> Void) -> Any { 0 }
    public func calendarItem(withIdentifier: String) -> EKCalendarItem? { nil }; public func calendarItems(withExternalIdentifier: String) -> [EKCalendarItem] { [] }
    public func event(withIdentifier: String) -> EKEvent? { nil }
    public func save(_ e: EKEvent, span: EKSpan, commit: Bool) throws {}; public func save(_ e: EKEvent, span: EKSpan) throws {}; public func remove(_ e: EKEvent, span: EKSpan, commit: Bool) throws {}; public func remove(_ e: EKEvent, span: EKSpan) throws {}
    public func save(_ r: EKReminder, commit: Bool) throws {}; public func remove(_ r: EKReminder, commit: Bool) throws {}
    public func saveCalendar(_ c: EKCalendar, commit: Bool) throws {}; public func removeCalendar(_ c: EKCalendar, commit: Bool) throws {}
    public func commit() throws {}; public func reset() {}; public func refreshSourcesIfNecessary() {}
}
