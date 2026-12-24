@_exported import Foundation
@_exported import CoreGraphics
public enum UIUserInterfaceStyle: Int, Sendable { case unspecified, light, dark }
public class UITraitCollection: NSObject, @unchecked Sendable { public init(userInterfaceStyle: UIUserInterfaceStyle) {}; public var userInterfaceStyle: UIUserInterfaceStyle { .light } }
public class UIColor: NSObject, @unchecked Sendable {
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public init(dynamicProvider: @escaping (UITraitCollection) -> UIColor) {}
    public init(white: CGFloat, alpha: CGFloat) {}
    public var cgColor: CGColor { CGColor(red: 0, green: 0, blue: 0, alpha: 1) }
    public func withAlphaComponent(_ a: CGFloat) -> UIColor { self }
    public func setFill() {}; public func setStroke() {}; public func set() {}
    public func resolvedColor(with: UITraitCollection) -> UIColor { self }
    public static let systemGroupedBackground = UIColor(white: 1, alpha: 1), secondarySystemGroupedBackground = UIColor(white: 1, alpha: 1), secondarySystemFill = UIColor(white: 1, alpha: 1), systemBackground = UIColor(white: 1, alpha: 1), label = UIColor(white: 1, alpha: 1), secondaryLabel = UIColor(white: 1, alpha: 1), tertiarySystemFill = UIColor(white: 1, alpha: 1), black = UIColor(white: 0, alpha: 1), white = UIColor(white: 1, alpha: 1), clear = UIColor(white: 1, alpha: 0), darkGray = UIColor(white: 0, alpha: 1), gray = UIColor(white: 0, alpha: 1), lightGray = UIColor(white: 0, alpha: 1), systemRed = UIColor(white: 0, alpha: 1)
}
public class UIFont: NSObject, @unchecked Sendable {
    public struct Weight: Hashable, Sendable { public static let regular = Weight(), medium = Weight(), semibold = Weight(), bold = Weight(), heavy = Weight(), black = Weight(), light = Weight() }
    public struct TextStyle: Hashable, Sendable { public static let title1 = TextStyle(), title2 = TextStyle(), title3 = TextStyle(), body = TextStyle(), caption1 = TextStyle(), largeTitle = TextStyle(), headline = TextStyle(), footnote = TextStyle() }
    public class func systemFont(ofSize: CGFloat, weight: Weight = .regular) -> UIFont { UIFont() }
    public class func monospacedSystemFont(ofSize: CGFloat, weight: Weight) -> UIFont { UIFont() }
    public class func monospacedDigitSystemFont(ofSize: CGFloat, weight: Weight) -> UIFont { UIFont() }
    public var lineHeight: CGFloat { 0 }
}
public class UIFontMetrics: NSObject { public init(forTextStyle: UIFont.TextStyle) {}; public func scaledValue(for value: CGFloat) -> CGFloat { value }; public static let `default` = UIFontMetrics(forTextStyle: .body) }
public class UIImage: NSObject, @unchecked Sendable {
    public init?(data: Data) {}; public init?(named: String) {}; public init?(systemName: String) {}; public init(cgImage: CGImage) {}
    public init?(contentsOfFile: String) {}
    public var cgImage: CGImage? { nil }; public var size: CGSize { .zero }
    public func draw(in rect: CGRect) {}; public func withTintColor(_ c: UIColor) -> UIImage { self }
    public func jpegData(compressionQuality: CGFloat) -> Data? { nil }
}
@MainActor open class UIResponder: NSObject { @discardableResult open func resignFirstResponder() -> Bool { true }; @discardableResult open func becomeFirstResponder() -> Bool { true } }
@MainActor open class UIView: UIResponder {
    public var backgroundColor: UIColor?; public var translatesAutoresizingMaskIntoConstraints = true
    public func addSubview(_ v: UIView) {}
    public var topAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor() }; public var bottomAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor() }
    public var leadingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }; public var trailingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    public var bounds: CGRect = .zero; public var frame: CGRect = .zero
    public struct AutoresizingMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let flexibleWidth = AutoresizingMask(rawValue: 2), flexibleHeight = AutoresizingMask(rawValue: 16) }
    public var autoresizingMask: AutoresizingMask = []
    public override init() { super.init() }
    public init(frame: CGRect) { super.init(); self.frame = frame }
    public var superview: UIView? { nil }; public var layer: CALayer { CALayer() }; public var alpha: CGFloat = 1; public var isUserInteractionEnabled = true; public var accessibilityElementsHidden = false
    public func removeFromSuperview() {}
    public func convert(_ rect: CGRect, to view: UIView?) -> CGRect { rect }
    public func resizableSnapshotView(from rect: CGRect, afterScreenUpdates afterUpdates: Bool, withCapInsets capInsets: UIEdgeInsets) -> UIView? { nil }
    public struct AnimationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let allowUserInteraction = AnimationOptions(rawValue: 2), curveEaseInOut = AnimationOptions(rawValue: 0), curveEaseOut = AnimationOptions(rawValue: 131072) }
    public class func animate(withDuration duration: TimeInterval, delay: TimeInterval, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {}
}
public class CALayer: NSObject { public var zPosition: CGFloat = 0; public func add(_ anim: CAAnimation, forKey key: String?) {} }
public class CAMediaTimingFunction: NSObject { public init(controlPoints c1x: Float, _ c1y: Float, _ c2x: Float, _ c2y: Float) {} }
public class CAAnimation: NSObject { public var timingFunction: CAMediaTimingFunction?; public var duration: Double = 0 }
public class CAPropertyAnimation: CAAnimation { public convenience init(keyPath path: String?) { self.init() }; public override init() { super.init() }; public var isAdditive = false }
public class CABasicAnimation: CAPropertyAnimation { public var fromValue: Any?; public var toValue: Any? }
@MainActor open class UICollectionReusableView: UIView {}
extension UIView { public func isDescendant(of view: UIView) -> Bool { false }; public func layoutIfNeeded() {}; public var subviews: [UIView] { [] }; public var window: UIWindow? { nil } }
@MainActor public enum UIAccessibility { public static var isReduceMotionEnabled: Bool { false } }
@MainActor open class UIScrollView: UIView {}
public class NSLayoutYAxisAnchor: NSObject { public func constraint(equalTo: NSLayoutYAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() } }
public class NSLayoutXAxisAnchor: NSObject { public func constraint(equalTo: NSLayoutXAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() } }
public class NSLayoutConstraint: NSObject { public class func activate(_ c: [NSLayoutConstraint]) {} }
@MainActor open class UIViewController: UIResponder {
    public init(nibName: String?, bundle: Bundle?) {}
    public override init() { super.init() }
    public required init?(coder: NSCoder) {}
    open func viewDidLoad() {}; open func viewWillAppear(_ animated: Bool) {}; open func viewDidAppear(_ animated: Bool) {}; open func viewDidDisappear(_ animated: Bool) {}
    public var view: UIView! = nil
    open var extensionContext: NSExtensionContext? { nil }
    public func addChild(_ c: UIViewController) {}; public func didMove(toParent: UIViewController?) {}
    public func dismiss(animated: Bool, completion: (() -> Void)? = nil) {}
    public func present(_ v: UIViewController, animated: Bool, completion: (() -> Void)? = nil) {}
    public var overrideUserInterfaceStyle: UIUserInterfaceStyle = .unspecified
    public var isModalInPresentation: Bool = false
}
@MainActor open class UINavigationController: UIViewController {}
@MainActor open class UIActivityViewController: UIViewController { public init(activityItems: [Any], applicationActivities: [UIActivity]?) { super.init() }; public required init?(coder: NSCoder) { super.init() } }
public class UIActivity: NSObject {}
public struct UIBackgroundTaskIdentifier: Hashable, Sendable { public static let invalid = UIBackgroundTaskIdentifier() }
@MainActor public final class UIApplication: UIResponder {
    public static let openSettingsURLString = ""
    public static var shared: UIApplication { fatalError() }
    public enum State: Int, Sendable { case active, inactive, background }
    public var applicationState: State { .active }
    public var connectedScenes: Set<UIScene> { [] }
    public var supportsAlternateIcons: Bool { true }
    public var alternateIconName: String? { nil }
    public func setAlternateIconName(_ name: String?) async throws {}
    public func setAlternateIconName(_ name: String?, completionHandler: ((Error?) -> Void)?) {}
    public func open(_ url: URL, options: [OpenExternalURLOptionsKey: Any] = [:], completionHandler: ((Bool) -> Void)? = nil) {}
    public struct OpenExternalURLOptionsKey: Hashable, Sendable {}
    public struct LaunchOptionsKey: Hashable, Sendable {}
    public static let willEnterForegroundNotification = Notification.Name("x"); public static let didEnterBackgroundNotification = Notification.Name("x")
    public func beginBackgroundTask(withName: String? = nil, expirationHandler: (@MainActor @Sendable () -> Void)? = nil) -> UIBackgroundTaskIdentifier { .invalid }
    public func endBackgroundTask(_ id: UIBackgroundTaskIdentifier) {}
    @discardableResult public func sendAction(_ action: Selector, to: Any?, from: Any?, for: UIEvent?) -> Bool { true }
}
public struct Selector: Sendable { public init(_ s: String) {} }
public class UIEvent: NSObject {}
@MainActor public protocol UIApplicationDelegate: NSObjectProtocol {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool
}
public class UIPrintInfo: NSObject {}
public class UIGraphicsPDFRendererFormat: NSObject { public var documentInfo: [String: Any] = [:]; public override init() {} }
public let kCGPDFContextTitle = "", kCGPDFContextCreator = ""
public class UIGraphicsPDFRendererContext: NSObject { public var cgContext: CGContext { fatalError() }; public func beginPage() {} ; public var pdfContextBounds: CGRect { .zero } }
public class UIGraphicsPDFRenderer: NSObject { public init(bounds: CGRect, format: UIGraphicsPDFRendererFormat) {}; public init(bounds: CGRect) {}; public func pdfData(actions: (UIGraphicsPDFRendererContext) -> Void) -> Data { Data() } }
public class UIBezierPath: NSObject { public override init() {}; public init(rect: CGRect) {}; public init(roundedRect: CGRect, cornerRadius: CGFloat) {}; public func move(to: CGPoint) {}; public func addLine(to: CGPoint) {}; public func close() {}; public func fill() {}; public func stroke() {}; public var lineWidth: CGFloat = 1 }
public enum NSTextAlignment: Int, Sendable { case left, center, right, justified, natural }
public enum NSLineBreakMode: Int, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
open class NSParagraphStyle: NSObject {}
public class NSMutableParagraphStyle: NSParagraphStyle { public var alignment: NSTextAlignment = .left; public var lineBreakMode: NSLineBreakMode = .byWordWrapping; public var lineSpacing: CGFloat = 0 }
public struct NSStringDrawingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let usesLineFragmentOrigin = NSStringDrawingOptions(rawValue: 1), usesFontLeading = NSStringDrawingOptions(rawValue: 2), truncatesLastVisibleLine = NSStringDrawingOptions(rawValue: 32) }
public class NSStringDrawingContext: NSObject {}
extension NSAttributedString.Key { public static let font = NSAttributedString.Key(rawValue: "f"), foregroundColor = NSAttributedString.Key(rawValue: "c"), paragraphStyle = NSAttributedString.Key(rawValue: "p"), kern = NSAttributedString.Key(rawValue: "k") }
extension NSAttributedString {
    public func draw(at: CGPoint) {}
    public func draw(in: CGRect) {}
    public func size() -> CGSize { .zero }
    public func boundingRect(with: CGSize, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) -> CGRect { .zero }
}
extension NSString {
    public func draw(at: CGPoint, withAttributes: [NSAttributedString.Key: Any]? = nil) {}
    public func draw(in: CGRect, withAttributes: [NSAttributedString.Key: Any]? = nil) {}
    public func size(withAttributes: [NSAttributedString.Key: Any]? = nil) -> CGSize { .zero }
    public func draw(with: CGRect, options: NSStringDrawingOptions = [], attributes: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) {}
    public func boundingRect(with: CGSize, options: NSStringDrawingOptions = [], attributes: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect { .zero }
}
public class UIPasteboard: NSObject { public static var general: UIPasteboard { UIPasteboard() }; public var string: String?; public var hasStrings: Bool { false } }
@MainActor public class UINotificationFeedbackGenerator: NSObject { public enum FeedbackType: Int { case success, warning, error }; public func notificationOccurred(_ t: FeedbackType) {}; public override init() {} }
@MainActor public class UIImpactFeedbackGenerator: NSObject { public enum FeedbackStyle: Int { case light, medium, heavy, soft, rigid }; public init(style: FeedbackStyle) {}; public func impactOccurred() {} }
@MainActor public class UIDevice: NSObject { public static var current: UIDevice { fatalError() }; public var systemVersion: String { "" } }

public enum UIKeyboardType: Int, Sendable { case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad, emailAddress, decimalPad, twitter, webSearch }
public struct UITextContentType: Hashable, Sendable { public static let URL = UITextContentType(), emailAddress = UITextContentType(), telephoneNumber = UITextContentType(), fullStreetAddress = UITextContentType(), location = UITextContentType() }
@MainActor public struct UIBackgroundRefreshStatus {}

public struct UIEdgeInsets: Equatable, Sendable { public var top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0; public init() {}; public static let zero = UIEdgeInsets() }
@MainActor open class UIScene: NSObject {}
@MainActor public final class UIWindowScene: UIScene { public var windows: [UIWindow] { [] } }
@MainActor open class UIWindow: UIView {}
extension UIView { public var safeAreaInsets: UIEdgeInsets { UIEdgeInsets() } }
