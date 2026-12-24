import Foundation
public enum CKAccountStatus: Int, Sendable { case couldNotDetermine, available, restricted, noAccount, temporarilyUnavailable }
public class CKContainer: NSObject, @unchecked Sendable { public init(identifier: String) {}; public func accountStatus() async throws -> CKAccountStatus { .available } }
public class CKDatabaseScopeBox {}
