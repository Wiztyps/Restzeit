// Foundation-Teile, die es nur auf Apple-Plattformen gibt.
@_exported import Foundation
@_exported import FoundationNetworking

public protocol NSFilePresenter: AnyObject {}
public final class NSFileCoordinator {
    public struct ReadingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let withoutChanges = ReadingOptions(rawValue: 1) }
    public struct WritingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let forDeleting = WritingOptions(rawValue: 1); public static let forReplacing = WritingOptions(rawValue: 8); public static let forMoving = WritingOptions(rawValue: 2) }
    public init(filePresenter: NSFilePresenter? = nil) {}
    public func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor reader: (URL) -> Void) {}
    public func coordinate(writingItemAt url: URL, options: WritingOptions = [], error outError: UnsafeMutablePointer<NSError?>?, byAccessor writer: (URL) -> Void) {}
}
extension URL {
    public func startAccessingSecurityScopedResource() -> Bool { false }
    public func stopAccessingSecurityScopedResource() {}
    public struct BookmarkCreationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let minimalBookmark = BookmarkCreationOptions(rawValue: 512) }
    public struct BookmarkResolutionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue } }
    public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data { Data() }
    public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale: inout Bool) throws { self = URL(fileURLWithPath: "/") }
}
extension FileManager {
    public func containerURL(forSecurityApplicationGroupIdentifier id: String) -> URL? { nil }
}
public struct LocalizedStringResource: ExpressibleByStringInterpolation, Equatable, Sendable {
    public struct StringInterpolation: StringInterpolationProtocol {
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {}
        public mutating func appendInterpolation(_ s: String) {}
        public mutating func appendInterpolation(_ s: Substring) {}
        public mutating func appendInterpolation(_ s: Int) {}
        public mutating func appendInterpolation(_ s: LocalizedStringResource) {}
    }
    public init(stringInterpolation: StringInterpolation) {}
    public init(stringLiteral value: String) {}
    public init(_ key: StaticString, defaultValue: String = "", table: String? = nil, comment: StaticString? = nil) {}
}
extension String { public init(localized r: LocalizedStringResource) { self = "" } }
extension NotificationCenter {
    public struct Notifications: AsyncSequence {
        public typealias Element = Notification
        public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Notification? { nil } }
        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    }
    public func notifications(named name: Notification.Name, object: AnyObject? = nil) -> Notifications { Notifications() }
}
public final class NSItemProvider: NSObject, @unchecked Sendable {
    public var registeredTypeIdentifiers: [String] { [] }
    public var suggestedName: String?
    public func hasItemConformingToTypeIdentifier(_ id: String) -> Bool { false }
    public func loadItem(forTypeIdentifier id: String, options: [AnyHashable: Any]? = nil) async throws -> any NSSecureCoding { fatalError() }
    @discardableResult public func loadDataRepresentation(forTypeIdentifier id: String, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress { Progress(totalUnitCount: 1) }
    public func canLoadObject<T>(ofClass: T.Type) -> Bool where T: _ObjectiveCBridgeable { false }
    public func loadObject<T>(ofClass: T.Type, completionHandler: @escaping @Sendable (T?, (any Error)?) -> Void) -> Progress where T: _ObjectiveCBridgeable { Progress(totalUnitCount: 1) }
    @discardableResult public func loadFileRepresentation(forTypeIdentifier id: String, completionHandler: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress { Progress(totalUnitCount: 1) }
}
public final class NSExtensionItem: NSObject {
    public var attributedTitle: NSAttributedString?
    public var attributedContentText: NSAttributedString?
    public var attachments: [NSItemProvider]?
    public var userInfo: [AnyHashable: Any]?
}
open class NSExtensionContext: NSObject {
    open var inputItems: [Any] { [] }
    open func completeRequest(returningItems items: [Any]?, completionHandler: ((Bool) -> Void)? = nil) {}
    open func cancelRequest(withError error: any Error) {}
    open func open(_ URL: URL, completionHandler: ((Bool) -> Void)? = nil) {}
}
extension ProcessInfo { public var isLowPowerModeEnabled: Bool { false } }
public func autoreleasepool<R>(invoking body: () throws -> R) rethrows -> R { try body() }
extension NSObject { public class func cancelPreviousPerformRequests(withTarget: Any) {} }

public let NSExtensionJavaScriptPreprocessingResultsKey = "NSExtensionJavaScriptPreprocessingResultsKey"

open class NSUserActivity: NSObject { open var activityType: String { "" }; open var userInfo: [AnyHashable: Any]?; open var title: String?; open var webpageURL: URL?; public init(activityType: String) {} }
