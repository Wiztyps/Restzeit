import Foundation
public protocol Publisher<Output, Failure> { associatedtype Output; associatedtype Failure: Error }
extension NotificationCenter {
    public struct Publisher: Combine.Publisher { public typealias Output = Notification; public typealias Failure = Never }
    public func publisher(for name: Notification.Name, object: AnyObject? = nil) -> Publisher { Publisher() }
}
public final class AnyCancellable {}
public protocol ObservableObject: AnyObject {}
