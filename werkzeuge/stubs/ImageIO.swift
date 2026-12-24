import Foundation
import CoreGraphics
public struct CFString: Hashable, ExpressibleByStringLiteral { public init(stringLiteral: String) {} }
public final class CGImageSource {}
public final class CFData { public init() {} }
public final class CFDictionary { public init() {} }
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { nil }
public func CGImageSourceCreateThumbnailAtIndex(_ s: CGImageSource, _ i: Int, _ options: CFDictionary?) -> CGImage? { nil }
public let kCGImageSourceCreateThumbnailFromImageAlways: CFString = "", kCGImageSourceCreateThumbnailWithTransform: CFString = "", kCGImageSourceThumbnailMaxPixelSize: CFString = ""
