import Foundation
import UIKit
import SwiftUI
public enum PDFDisplayBox: Int, Sendable { case mediaBox, cropBox }
public class PDFPage: NSObject { public var string: String? { nil }; public func thumbnail(of: CGSize, for: PDFDisplayBox) -> UIImage { fatalError() } }
public class PDFDocument: NSObject { public init?(data: Data) {}; public init?(url: URL) {}; public var pageCount: Int { 0 }; public func page(at: Int) -> PDFPage? { nil }; public var string: String? { nil } }
