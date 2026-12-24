import Foundation
public class CNPhoneNumber: NSObject, @unchecked Sendable { public var stringValue: String { "" } }
public class CNLabeledValue<V>: NSObject { public var value: V { fatalError() }; public var label: String? { nil } }
public class CNPostalAddress: NSObject { public var street: String { "" }; public var postalCode: String { "" }; public var city: String { "" } }
public class CNContact: NSObject { public var givenName: String { "" }; public var familyName: String { "" }; public var organizationName: String { "" }; public var phoneNumbers: [CNLabeledValue<CNPhoneNumber>] { [] }; public var emailAddresses: [CNLabeledValue<NSString>] { [] }; public var postalAddresses: [CNLabeledValue<CNPostalAddress>] { [] } }
public class CNContactVCardSerialization: NSObject { public class func contacts(with: Data) throws -> [CNContact] { [] } }
