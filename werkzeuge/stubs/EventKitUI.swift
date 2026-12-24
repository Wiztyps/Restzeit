import Foundation
import UIKit
import EventKit
public enum EKCalendarChooserSelectionStyle: Int { case single, multiple }; public enum EKCalendarChooserDisplayStyle: Int { case allCalendars, writableCalendarsOnly }
@MainActor public protocol EKCalendarChooserDelegate: AnyObject { func calendarChooserDidFinish(_ c: EKCalendarChooser); func calendarChooserDidCancel(_ c: EKCalendarChooser); func calendarChooserSelectionDidChange(_ c: EKCalendarChooser) }
extension EKCalendarChooserDelegate { public func calendarChooserDidFinish(_ c: EKCalendarChooser) {}; public func calendarChooserDidCancel(_ c: EKCalendarChooser) {}; public func calendarChooserSelectionDidChange(_ c: EKCalendarChooser) {} }
@MainActor public class EKCalendarChooser: UIViewController { public init(selectionStyle: EKCalendarChooserSelectionStyle, displayStyle: EKCalendarChooserDisplayStyle, entityType: EKEntityType, eventStore: EKEventStore) { super.init() }; public required init?(coder: NSCoder) { super.init() }; public weak var delegate: EKCalendarChooserDelegate?; public var selectedCalendars: Set<EKCalendar> = [] }
@MainActor public protocol EKEventEditViewDelegate: AnyObject { func eventEditViewController(_ c: EKEventEditViewController, didCompleteWith a: EKEventEditViewAction) }
public enum EKEventEditViewAction: Int, Sendable { case canceled, saved, deleted }
@MainActor public class EKEventEditViewController: UINavigationController { public var eventStore: EKEventStore!; public var event: EKEvent?; public weak var editViewDelegate: EKEventEditViewDelegate? }
