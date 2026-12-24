@_exported import Foundation
public final class CGColorSpace: @unchecked Sendable { public init?(name: CFStringName) {}; public static let sRGB = CFStringName(); }
public struct CFStringName: Sendable { public init() {} }
public enum CGColorRenderingIntent: Sendable { case defaultIntent }
public final class CGColor: @unchecked Sendable {
    public func converted(to: CGColorSpace, intent: CGColorRenderingIntent, options: [AnyHashable: Any]?) -> CGColor? { nil }
    public var components: [CGFloat]? { nil }
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
}
public final class CGImage: @unchecked Sendable { public var width: Int { 0 }; public var height: Int { 0 } }
public final class CGContext: @unchecked Sendable {
    public func saveGState() {}; public func restoreGState() {}
    public func setFillColor(_ c: CGColor) {}; public func setStrokeColor(_ c: CGColor) {}; public func setLineWidth(_ w: CGFloat) {}
    public func fill(_ r: CGRect) {}; public func stroke(_ r: CGRect) {}; public func move(to: CGPoint) {}; public func addLine(to: CGPoint) {}; public func strokePath() {}; public func fillPath() {}
    public func translateBy(x: CGFloat, y: CGFloat) {}; public func scaleBy(x: CGFloat, y: CGFloat) {}
}
public struct CGAffineTransform: Sendable, Equatable {
    public init() {}
    public init(scaleX: CGFloat, y: CGFloat) {}; public init(translationX: CGFloat, y: CGFloat) {}; public init(rotationAngle: CGFloat) {}
    public static let identity = CGAffineTransform()
    public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }; public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { self }; public func rotated(by: CGFloat) -> CGAffineTransform { self }
}
public enum CGLineCap: Int32, Sendable { case butt, round, square }
public enum CGLineJoin: Int32, Sendable { case miter, round, bevel }
