import Foundation
public class NSManagedObjectModel: NSObject { public class func makeManagedObjectModel(for: [Any.Type], mergedWith: NSManagedObjectModel? = nil) -> NSManagedObjectModel? { nil } }
public class NSPersistentStoreDescription: NSObject { public init(url: URL) {}; public var cloudKitContainerOptions: NSPersistentCloudKitContainerOptions?; public var shouldAddStoreAsynchronously = false; public var url: URL? }
public class NSPersistentCloudKitContainerOptions: NSObject { public init(containerIdentifier: String) {} }
public class NSPersistentStoreCoordinator: NSObject { public func remove(_ s: NSPersistentStore) throws {}; public var persistentStores: [NSPersistentStore] { [] } }
public class NSPersistentStore: NSObject {}
public class NSPersistentContainer: NSObject { public init(name: String, managedObjectModel: NSManagedObjectModel) {}; public var persistentStoreDescriptions: [NSPersistentStoreDescription] = []; public var persistentStoreCoordinator: NSPersistentStoreCoordinator { fatalError() }; public func loadPersistentStores(completionHandler: @escaping (NSPersistentStoreDescription, Error?) -> Void) {} }
public struct NSPersistentCloudKitContainerSchemaInitializationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue } }
public class NSPersistentCloudKitContainer: NSPersistentContainer { public func initializeCloudKitSchema(options: NSPersistentCloudKitContainerSchemaInitializationOptions = []) throws {}; public static let eventChangedNotification = Notification.Name("x"); public static let eventNotificationUserInfoKey = "x"; public enum EventType: Int { case setup, `import`, export }; public class Event: NSObject { public var type: EventType { .setup }; public var endDate: Date? { nil }; public var succeeded: Bool { true }; public var error: Error? { nil } } }
extension Notification.Name { public static let NSPersistentStoreRemoteChange = Notification.Name("x") }
extension NSManagedObjectModel { public class func _m() {} }
