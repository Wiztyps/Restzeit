import Foundation
public class BGTaskRequest: NSObject { public var earliestBeginDate: Date? }
public class BGAppRefreshTaskRequest: BGTaskRequest { public init(identifier: String) {} }
public class BGProcessingTaskRequest: BGTaskRequest { public init(identifier: String) {} }
public class BGTaskScheduler: NSObject, @unchecked Sendable { public class var shared: BGTaskScheduler { fatalError() }; public func submit(_ r: BGTaskRequest) throws {}; public func cancel(taskRequestWithIdentifier: String) {} }
