import Foundation
public struct UTType: Hashable, Sendable {
    public let identifier: String
    public init?(_ identifier: String) { self.identifier = identifier }
    public init?(filenameExtension: String, conformingTo: UTType = .data) { identifier = "" }
    public init(exportedAs: String) { identifier = exportedAs }
    init(id: String) { identifier = id }
    public func conforms(to: UTType) -> Bool { false }
    public var preferredFilenameExtension: String? { nil }
    public static let content = UTType(id: "public.content"), data = UTType(id: "public.data"), json = UTType(id: "public.json"), commaSeparatedText = UTType(id: "csv"), folder = UTType(id: "folder")
    public static let plainText = UTType(id: "text"), text = UTType(id: "text"), utf8PlainText = UTType(id: "utf8"), calendarEvent = UTType(id: "cal"), pdf = UTType(id: "pdf"), image = UTType(id: "img"), url = UTType(id: "url"), fileURL = UTType(id: "file"), vCard = UTType(id: "vcf"), html = UTType(id: "html"), rtf = UTType(id: "rtf"), propertyList = UTType(id: "plist"), item = UTType(id: "item"), png = UTType(id: "png"), jpeg = UTType(id: "jpeg")
}
