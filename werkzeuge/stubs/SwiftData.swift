import Foundation
@_exported import Observation
import SwiftUI
public protocol PersistentModel: AnyObject, Observable, Hashable, Identifiable { var persistentModelID: PersistentIdentifier { get } }
public struct PersistentIdentifier: Hashable, Identifiable, Sendable { public var id: Int { 0 } }
extension PersistentModel {
    public var persistentModelID: PersistentIdentifier { PersistentIdentifier() }
    public static func == (a: Self, b: Self) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
    public var modelContext: ModelContext? { nil }
    public var isDeleted: Bool { false }
}
public class _ModelBase {}
public final class Schema: @unchecked Sendable {
    public struct Version: Sendable { public init(_ a: Int, _ b: Int, _ c: Int) {} }
    public init(_ types: [any PersistentModel.Type], version: Version = Version(1, 0, 0)) {}
    public init(versionedSchema: any VersionedSchema.Type) {}
    public enum DeleteRule: Sendable { case noAction, nullify, cascade, deny }
}
public protocol VersionedSchema { static var versionIdentifier: Schema.Version { get }; static var models: [any PersistentModel.Type] { get } }
public enum MigrationStage { case lightweight(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type) }
public protocol SchemaMigrationPlan { static var schemas: [any VersionedSchema.Type] { get }; static var stages: [MigrationStage] { get } }
public struct ModelConfiguration: Identifiable, Hashable, Sendable {
    public var id: String { "" }
    public struct CloudKitDatabase: Sendable { public static let automatic = CloudKitDatabase(), none = CloudKitDatabase(); public static func `private`(_ s: String) -> CloudKitDatabase { CloudKitDatabase() } }
    public struct GroupContainer: Sendable { public static let automatic = GroupContainer(), none = GroupContainer(); public static func identifier(_ s: String) -> GroupContainer { GroupContainer() } }
    public init(_ name: String? = nil, schema: Schema? = nil, isStoredInMemoryOnly: Bool = false, allowsSave: Bool = true, groupContainer: GroupContainer = .automatic, cloudKitDatabase: CloudKitDatabase = .automatic) {}
    public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true, cloudKitDatabase: CloudKitDatabase = .automatic) {}
    public var url: URL { fatalError() }
}
public final class ModelContainer: @unchecked Sendable {
    public init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: [ModelConfiguration]) throws {}
    public convenience init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws { try self.init(for: schema, migrationPlan: migrationPlan, configurations: configurations) }
    @MainActor public var mainContext: ModelContext { fatalError() }
}
public struct FetchDescriptor<T: PersistentModel> { public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) {}; public var predicate: Predicate<T>?; public var sortBy: [SortDescriptor<T>] = []; public var fetchLimit: Int?; public var fetchOffset: Int?; public var includePendingChanges = true; public var relationshipKeyPathsForPrefetching: [PartialKeyPath<T>] = []; public var propertiesToFetch: [PartialKeyPath<T>] = [] }
public final class ModelContext {
    public init(_ c: ModelContainer) {}
    public var autosaveEnabled = true
    public var hasChanges: Bool { false }
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [T] { [] }
    public func fetchCount<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> Int { 0 }
    public func insert<T: PersistentModel>(_ m: T) {}
    public func delete<T: PersistentModel>(_ m: T) {}
    public func delete<T: PersistentModel>(model: T.Type, where: Predicate<T>? = nil, includeSubclasses: Bool = true) throws {}
    public func save() throws {}
    public func rollback() {}
    public func transaction(block: () throws -> Void) throws {}
    public static let didSave = Notification.Name("x")
    public var container: ModelContainer { fatalError() }
}
@MainActor @propertyWrapper public struct Query<Element: PersistentModel, Result> { init(_x: Int) {}; public var wrappedValue: Result { fatalError() } }
extension Query where Result == [Element] {
    public init() { self.init(_x: 0) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = []) { self.init(_x: 0) }
    public init<V: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, V> & Sendable, order: SortOrder = .forward) { self.init(_x: 0) }
    public init<V: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, V?> & Sendable, order: SortOrder = .forward) { self.init(_x: 0) }
    public init(_ d: FetchDescriptor<Element>, animation: Animation? = nil) { self.init(_x: 0) }
}
extension View { public nonisolated func modelContainer(_ c: ModelContainer) -> some View { self }; public nonisolated func modelContext(_ c: ModelContext) -> some View { self } }
extension Scene { public func modelContainer(_ c: ModelContainer) -> some Scene { self } }
extension EnvironmentValues { public var modelContext: ModelContext { get { fatalError() } set {} } }
