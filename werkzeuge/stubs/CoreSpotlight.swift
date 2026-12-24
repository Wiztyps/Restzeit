import Foundation
import UniformTypeIdentifiers
public let CSSearchableItemActionType = "com.apple.corespotlightitem"
public let CSSearchableItemActivityIdentifier = "kCSSearchableItemActivityIdentifier"
open class CSSearchableItemAttributeSet: NSObject { public init(contentType: UTType) {}; open var title: String?; open var displayName: String?; open var contentDescription: String?; open var keywords: [String]?; open var startDate: Date?; open var endDate: Date? }
open class CSSearchableItem: NSObject { public init(uniqueIdentifier: String?, domainIdentifier: String?, attributeSet: CSSearchableItemAttributeSet) {}; open var expirationDate: Date! }
open class CSSearchableIndex: NSObject { open class func isIndexingAvailable() -> Bool { true }; open class func `default`() -> CSSearchableIndex { CSSearchableIndex() }
    open func indexSearchableItems(_ items: [CSSearchableItem]) async throws {}
    open func deleteSearchableItems(withIdentifiers: [String]) async throws {}
    open func deleteSearchableItems(withDomainIdentifiers: [String]) async throws {}
    open func deleteAllSearchableItems() async throws {} }
