import Foundation
public protocol ActivityAttributes: Decodable, Encodable { associatedtype ContentState: Decodable, Encodable, Hashable }
public struct ActivityContent<State: Codable & Hashable> { public var state: State; public var staleDate: Date?; public var relevanceScore: Double; public init(state: State, staleDate: Date?, relevanceScore: Double = 0.0) { self.state = state; self.staleDate = staleDate; self.relevanceScore = relevanceScore } }
extension ActivityContent: Sendable where State: Sendable {}
public enum ActivityState: Codable, Hashable, Sendable { case active, pending, stale, ended, dismissed }
public enum ActivityStyle: Codable, Hashable, Sendable { case standard, transient }
public struct PushType: Sendable { public static let token = PushType() }
public struct ActivityUIDismissalPolicy: Equatable, Sendable { public static let `default` = ActivityUIDismissalPolicy(), immediate = ActivityUIDismissalPolicy(); public static func after(_ d: Date) -> ActivityUIDismissalPolicy { ActivityUIDismissalPolicy() } }
public struct AlertConfiguration: Equatable, Sendable { public struct AlertSound: Equatable, Sendable { public static var `default`: AlertSound { AlertSound() }; public static func named(_ n: String) -> AlertSound { AlertSound() } }
    public var title: LocalizedStringResource; public var body: LocalizedStringResource; public var sound: AlertSound
    public init(title: LocalizedStringResource, body: LocalizedStringResource, sound: AlertSound) { self.title = title; self.body = body; self.sound = sound } }
public final class ActivityAuthorizationInfo: @unchecked Sendable { public init() {}; public final var areActivitiesEnabled: Bool { true } }
public final class Activity<Attributes: ActivityAttributes>: Identifiable, @unchecked Sendable {
    public typealias ContentState = Attributes.ContentState
    public static var activities: [Activity<Attributes>] { [] }
    public let id: String; public let attributes: Attributes; public var content: ActivityContent<Activity<Attributes>.ContentState> { fatalError() }; public var activityState: ActivityState { .active }
    init(_ a: Attributes) { id = ""; attributes = a }
    public static func request(attributes: Attributes, content: ActivityContent<Activity<Attributes>.ContentState>, pushType: PushType? = nil) throws -> Activity<Attributes> { fatalError() }
    public static func request(attributes: Attributes, content: ActivityContent<Activity<Attributes>.ContentState>, pushType: PushType? = nil, style: ActivityStyle) throws -> Activity<Attributes> { fatalError() }
    public static func request(attributes: Attributes, content: ActivityContent<Activity<Attributes>.ContentState>, pushType: PushType? = nil, style: ActivityStyle, alertConfiguration: AlertConfiguration, start: Date) throws -> Activity<Attributes> { fatalError() }
    public func update(_ content: ActivityContent<Activity<Attributes>.ContentState>) async {}
    public func end(_ content: ActivityContent<Activity<Attributes>.ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy = .default) async {}
}
