@_exported import Foundation
@_exported import CoreGraphics
@_exported import Observation
import UIKit
import UniformTypeIdentifiers

// MARK: View
@MainActor @preconcurrency public protocol View { associatedtype Body: View; @ViewBuilder @MainActor @preconcurrency var body: Body { get } }
extension Never: View { public var body: Never { fatalError() } }
@MainActor @preconcurrency public protocol _Prim: View where Body == Never {}
extension _Prim { public var body: Never { fatalError() } }
public struct EmptyView: _Prim { public init() {} }
public struct AnyView: _Prim { public init<V: View>(_ v: V) {}; public init<V: View>(erasing v: V) {} }
public struct TupleView<T>: _Prim { init() {} }
public struct _ConditionalContent<A, B> { init() {} }
extension _ConditionalContent: View where A: View, B: View { public typealias Body = Never; public var body: Never { fatalError() } }
extension Optional: View where Wrapped: View { public typealias Body = Never; public var body: Never { fatalError() } }
public struct Group<Content> { init() {} }
extension Group: View where Content: View { public typealias Body = Never; public var body: Never { fatalError() }; public init(@ViewBuilder content: () -> Content) { self.init() } }
@resultBuilder public struct ViewBuilder {
    public static func buildExpression<Content: View>(_ content: Content) -> Content { content }
    @available(*, unavailable) public static func buildExpression(_ invalid: Any) -> some View { EmptyView() }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<Content: View>(_ content: Content) -> Content { content }
    public static func buildBlock<each Content: View>(_ content: repeat each Content) -> TupleView<(repeat each Content)> { TupleView() }
    public static func buildIf<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildEither<A: View, B: View>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent() }
    public static func buildEither<A: View, B: View>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent() }
    public static func buildLimitedAvailability<Content: View>(_ content: Content) -> AnyView { AnyView(content) }
}
@MainActor @preconcurrency public protocol ViewModifier { associatedtype Body: View; typealias Content = _ViewModifier_Content<Self>; @ViewBuilder @MainActor @preconcurrency func body(content: Content) -> Body }
public struct _ViewModifier_Content<M: ViewModifier>: _Prim {}
public struct ModifiedContent<C, M> { init() {} }
extension ModifiedContent: View where C: View { public typealias Body = Never; public var body: Never { fatalError() } }

// MARK: Property Wrapper
@frozen @propertyWrapper public struct State<Value> {
    public init(wrappedValue value: Value) { self.v = value }
    public init(initialValue value: Value) { self.v = value }
    var v: Value
    public var wrappedValue: Value { get { v } nonmutating set {} }
    public var projectedValue: Binding<Value> { fatalError() }
}
extension State where Value: ExpressibleByNilLiteral { public init() { self.init(wrappedValue: nil) } }
@propertyWrapper @dynamicMemberLookup public struct Binding<Value> {
    @preconcurrency public init(get: @escaping @isolated(any) @Sendable () -> Value, set: @escaping @isolated(any) @Sendable (Value) -> Void) {}
    public static func constant(_ value: Value) -> Binding<Value> { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }
    public var projectedValue: Binding<Value> { self }
    public init(projectedValue: Binding<Value>) { fatalError() }
    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> { fatalError() }
    public init<V>(_ base: Binding<V>) where Value == V? { fatalError() }
    public init?(_ base: Binding<Value?>) { fatalError() }
    public func animation(_ a: Animation? = .default) -> Binding<Value> { self }
}
extension Binding: Identifiable where Value: Identifiable { public var id: Value.ID { wrappedValue.id } }
extension Binding: Sequence where Value: MutableCollection { public typealias Element = Binding<Value.Element>; public typealias Iterator = IndexingIterator<Binding<Value>>; public typealias SubSequence = Slice<Binding<Value>> }
extension Binding: Collection where Value: MutableCollection {
    public typealias Index = Value.Index; public typealias Indices = Value.Indices
    public var startIndex: Index { fatalError() }; public var endIndex: Index { fatalError() }; public var indices: Value.Indices { fatalError() }
    public func index(after i: Index) -> Index { fatalError() }
    public subscript(position: Index) -> Binding<Value.Element> { fatalError() }
}
@dynamicMemberLookup @propertyWrapper public struct Bindable<Value> {
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }
    public var projectedValue: Bindable<Value> { self }
    @available(*, unavailable) public init(wrappedValue: Value) { fatalError() }
    init(_x: Int) {}
}
extension Bindable where Value: AnyObject, Value: Observable {
    public init(wrappedValue: Value) { self.init(_x: 0) }
    public init(_ v: Value) { self.init(_x: 0) }
    public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>) -> Binding<Subject> { fatalError() }
}
@propertyWrapper public struct Environment<Value> {
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) {}
    public var wrappedValue: Value { fatalError() }
}
extension Environment { public init(_ objectType: Value.Type) where Value: AnyObject, Value: Observable {} }
public protocol EnvironmentKey { associatedtype Value; static var defaultValue: Value { get } }
public struct EnvironmentValues {
    public init() {}
    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value { get { K.defaultValue } set {} }
    public var locale: Locale { get { .current } set {} }
    public var calendar: Calendar { get { .current } set {} }
    public var colorScheme: ColorScheme { get { .light } set {} }
    public var scenePhase: ScenePhase { get { .active } set {} }
    public var dismiss: DismissAction { DismissAction() }
    public var openURL: OpenURLAction { get { OpenURLAction { _ in .handled } } set {} }
    public var dynamicTypeSize: DynamicTypeSize { get { .large } set {} }
    public var accessibilityReduceMotion: Bool { false }
    public var isEnabled: Bool { get { true } set {} }
    public var displayScale: CGFloat { get { 2 } set {} }
    public var editMode: Binding<EditMode>? { get { nil } set {} }
    public var redactionReasons: RedactionReasons { get { [] } set {} }
    public var isSearching: Bool { false }
    public var horizontalSizeClass: UserInterfaceSizeClass? { get { nil } set {} }
}
public enum UserInterfaceSizeClass: Sendable { case compact, regular }
public struct RedactionReasons: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let placeholder = RedactionReasons(rawValue: 1), privacy = RedactionReasons(rawValue: 2) }
public enum EditMode: Sendable { case inactive, transient, active; public var isEditing: Bool { false } }
@MainActor public struct DismissAction { public func callAsFunction() {} ; public nonisolated init() {} }
@MainActor public struct OpenURLAction { public struct Result: Sendable { public static let handled = Result(), discarded = Result(), systemAction = Result() }; public nonisolated init(handler: @escaping (URL) -> Result) {}; public func callAsFunction(_ url: URL) {}; public func callAsFunction(_ url: URL, completion: @escaping (Bool) -> Void) {} }
public enum ScenePhase: Comparable, Sendable { case background, inactive, active }
public enum ColorScheme: CaseIterable, Sendable, Hashable { case light, dark }
public enum DynamicTypeSize: Comparable, Hashable, CaseIterable, Sendable { case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge, accessibility1, accessibility2, accessibility3, accessibility4, accessibility5; public var isAccessibilitySize: Bool { self >= .accessibility1 } }
@propertyWrapper public struct AppStorage<Value> {
    init(_x: Int) {}
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }
    public var projectedValue: Binding<Value> { fatalError() }
}
extension AppStorage {
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Bool { self.init(_x: 0) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Int { self.init(_x: 0) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Double { self.init(_x: 0) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == String { self.init(_x: 0) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == String { self.init(_x: 0) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == Int { self.init(_x: 0) }
}
@propertyWrapper public struct FocusState<Value: Hashable> {
    @propertyWrapper public struct Binding { public init(_never: Never) {}; public var wrappedValue: Value { get { fatalError() } nonmutating set {} }; public var projectedValue: FocusState<Value>.Binding { self } }
    public init() where Value == Bool {}
    public init<T: Hashable>() where Value == T? {}
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }
    public var projectedValue: FocusState<Value>.Binding { fatalError() }
}
@propertyWrapper public struct ScaledMetric<Value: BinaryFloatingPoint> { public init(wrappedValue: Value, relativeTo: Font.TextStyle) { self.wrappedValue = wrappedValue }; public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }; public var wrappedValue: Value }
@propertyWrapper public struct Namespace { public init() {}; public var wrappedValue: ID { ID() }; public struct ID: Hashable, Sendable {} }
@propertyWrapper public struct GestureState<Value> { public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }; public var wrappedValue: Value; public var projectedValue: GestureState<Value> { self } }
@MainActor @propertyWrapper public struct UIApplicationDelegateAdaptor<D: NSObject & UIApplicationDelegate> { public init(_ t: D.Type = D.self) {}; public var wrappedValue: D { fatalError() } }

// MARK: App
@MainActor public protocol App { associatedtype Body: Scene; @SceneBuilder var body: Body { get }; init() }
extension App { public static func main() {} }
@MainActor public protocol Scene { associatedtype Body: Scene; @SceneBuilder var body: Body { get } }
extension Never: Scene {}
@resultBuilder public struct SceneBuilder { public static func buildBlock<C: Scene>(_ c: C) -> C { c } }
public struct WindowGroup<Content: View>: Scene { public init(@ViewBuilder content: () -> Content) {}; public var body: Never { fatalError() } }
public struct BackgroundTask<Request, Response>: Sendable { public static func appRefresh(_ id: String) -> BackgroundTask<Void, Void> { BackgroundTask<Void, Void>() } }
extension Scene {
    public func backgroundTask<D, R>(_ task: BackgroundTask<D, R>, action: @escaping @Sendable (D) async -> R) -> some Scene { self }
    public func environment<V>(_ k: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> some Scene { self }
}

// MARK: Text & Schrift
public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation {
    public init(_ value: String) {}; public init(stringLiteral value: String) {}
    public struct StringInterpolation: StringInterpolationProtocol {
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {}
        public mutating func appendInterpolation(_ s: String) {}
        public mutating func appendInterpolation<T: _FormatSpecifiable>(_ value: T) {}
        public mutating func appendInterpolation(_ image: Image) {}
        public mutating func appendInterpolation(_ text: Text) {}
        public mutating func appendInterpolation<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String {}
    }
    public init(stringInterpolation: StringInterpolation) {}
}
public protocol _FormatSpecifiable: Equatable {}
extension Int: _FormatSpecifiable {}; extension Double: _FormatSpecifiable {}; extension CGFloat: _FormatSpecifiable {}
public struct Text: _Prim, Equatable {
    public init(verbatim: String) {}
    @_disfavoredOverload public init<S: StringProtocol>(_ content: S) {}
    public init(_ key: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) {}
    @_disfavoredOverload public init(_ r: LocalizedStringResource) {}
    public init(_ a: AttributedString) {}
    public init(timerInterval: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) {}
    public struct DateStyle: Sendable { public static let time = DateStyle(), date = DateStyle(), relative = DateStyle(), offset = DateStyle(), timer = DateStyle() }
    public init(_ date: Date, style: DateStyle) {}
    public init(_ image: Image) {}
    public init<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String {}
    public static func + (l: Text, r: Text) -> Text { l }
    public func font(_ f: Font?) -> Text { self }; public func fontWeight(_ w: Font.Weight?) -> Text { self }; public func bold() -> Text { self }; public func italic() -> Text { self }
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> Text { self }; public func foregroundColor(_ c: Color?) -> Text { self }
    public func monospacedDigit() -> Text { self }; public func strikethrough(_ b: Bool = true, color: Color? = nil) -> Text { self }; public func underline(_ b: Bool = true, color: Color? = nil) -> Text { self }
    public func kerning(_ k: CGFloat) -> Text { self }; public func tracking(_ k: CGFloat) -> Text { self }; public func baselineOffset(_ k: CGFloat) -> Text { self }
    public func fontWidth(_ w: Font.Width?) -> Text { self }; public func fontDesign(_ d: Font.Design?) -> Text { self }
    public enum Case: Sendable { case uppercase, lowercase }
    public enum TruncationMode: Sendable { case head, tail, middle }
}
public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Sendable { case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2 }
    public enum Design: Hashable, Sendable { case `default`, serif, rounded, monospaced }
    public struct Weight: Hashable, Sendable { public static let ultraLight = Weight(), thin = Weight(), light = Weight(), regular = Weight(), medium = Weight(), semibold = Weight(), bold = Weight(), heavy = Weight(), black = Weight() }
    public struct Width: Hashable, Sendable { public init(_ v: CGFloat) {}; init() {}; public static let compressed = Width(), condensed = Width(), standard = Width(), expanded = Width() }
    public enum Leading: Sendable { case standard, tight, loose }
    public static let largeTitle = Font(), title = Font(), title2 = Font(), title3 = Font(), headline = Font(), subheadline = Font(), body = Font(), callout = Font(), footnote = Font(), caption = Font(), caption2 = Font()
    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font() }
    public static func system(_ style: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font { Font() }
    public func weight(_ w: Weight) -> Font { self }; public func bold() -> Font { self }; public func italic() -> Font { self }; public func monospacedDigit() -> Font { self }; public func monospaced() -> Font { self }; public func width(_ w: Width) -> Font { self }; public func leading(_ l: Leading) -> Font { self }; public func smallCaps() -> Font { self }
}
// MARK: Farben & Stile
public protocol ShapeStyle: Sendable {}
public struct Color: Hashable, ShapeStyle, _Prim, Sendable {
    public enum RGBColorSpace: Sendable { case sRGB, sRGBLinear, displayP3 }
    public nonisolated init(_ s: RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public nonisolated init(uiColor: UIColor) {}
    public nonisolated init(_ c: UIColor) {}
    public nonisolated init(_ name: String, bundle: Bundle? = nil) {}
    public nonisolated init(white: Double, opacity: Double = 1) {}
    public nonisolated func opacity(_ o: Double) -> Color { self }
    public nonisolated var gradient: AnyGradient { AnyGradient() }
    public nonisolated static let red = Color(white: 0), orange = Color(white: 0), yellow = Color(white: 0), green = Color(white: 0), blue = Color(white: 0), white = Color(white: 0), black = Color(white: 0), clear = Color(white: 0), primary = Color(white: 0), secondary = Color(white: 0), accentColor = Color(white: 0), pink = Color(white: 0), gray = Color(white: 0), purple = Color(white: 0), indigo = Color(white: 0), teal = Color(white: 0), mint = Color(white: 0), brown = Color(white: 0), cyan = Color(white: 0)
}
extension ShapeStyle where Self == Color { public static var red: Color { .red }; public static var orange: Color { .orange }; public static var yellow: Color { .yellow }; public static var green: Color { .green }; public static var blue: Color { .blue }; public static var white: Color { .white }; public static var black: Color { .black }; public static var clear: Color { .clear }; public static var pink: Color { .pink }; public static var gray: Color { .gray }; public static var purple: Color { .purple }; public static var indigo: Color { .indigo } }
public struct AnyGradient: ShapeStyle, Hashable {}
public struct Gradient: ShapeStyle, Equatable { public struct Stop: Equatable, Sendable { public init(color: Color, location: CGFloat) {} }; public init(colors: [Color]) {}; public init(stops: [Stop]) {} }
public struct LinearGradient: ShapeStyle, _Prim { public nonisolated init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {}; public nonisolated init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) {}; public nonisolated init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) {} }
public struct RadialGradient: ShapeStyle, _Prim { public nonisolated init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {} }
public struct HierarchicalShapeStyle: ShapeStyle { public static let primary = HierarchicalShapeStyle(), secondary = HierarchicalShapeStyle(), tertiary = HierarchicalShapeStyle(), quaternary = HierarchicalShapeStyle() }
extension ShapeStyle where Self == HierarchicalShapeStyle { public static var primary: HierarchicalShapeStyle { .primary }; public static var secondary: HierarchicalShapeStyle { .secondary }; public static var tertiary: HierarchicalShapeStyle { .tertiary }; public static var quaternary: HierarchicalShapeStyle { .quaternary } }
public struct TintShapeStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == TintShapeStyle { public static var tint: TintShapeStyle { TintShapeStyle() } }
public struct BackgroundStyle: ShapeStyle {}; extension ShapeStyle where Self == BackgroundStyle { public static var background: BackgroundStyle { BackgroundStyle() } }
public struct SeparatorShapeStyle: ShapeStyle {}; extension ShapeStyle where Self == SeparatorShapeStyle { public static var separator: SeparatorShapeStyle { SeparatorShapeStyle() } }
public struct Material: ShapeStyle { public static let regularMaterial = Material(), thinMaterial = Material(), ultraThinMaterial = Material(), thickMaterial = Material(), bar = Material() }
extension ShapeStyle where Self == Material { public static var regularMaterial: Material { .regularMaterial }; public static var thinMaterial: Material { .thinMaterial }; public static var ultraThinMaterial: Material { .ultraThinMaterial }; public static var bar: Material { .bar } }
public struct AnyShapeStyle: ShapeStyle { public init<S: ShapeStyle>(_ s: S) {} }
public struct UnitPoint: Hashable, Sendable { public init(x: CGFloat, y: CGFloat) {}; public static let topLeading = UnitPoint(x: 0, y: 0), bottomTrailing = UnitPoint(x: 1, y: 1), top = UnitPoint(x: 0, y: 0), bottom = UnitPoint(x: 0, y: 0), center = UnitPoint(x: 0, y: 0), leading = UnitPoint(x: 0, y: 0), trailing = UnitPoint(x: 0, y: 0), topTrailing = UnitPoint(x: 0, y: 0), bottomLeading = UnitPoint(x: 0, y: 0), zero = UnitPoint(x: 0, y: 0) }
// MARK: Geometrie & Formen
public struct Angle: Hashable, Sendable { public static func degrees(_ d: Double) -> Angle { Angle() }; public static func radians(_ d: Double) -> Angle { Angle() }; public static let zero = Angle() }
public struct StrokeStyle: Equatable, Sendable { public init(lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0) {} }
public struct EdgeInsets: Equatable, Sendable { public var top: CGFloat = 0; public var leading: CGFloat = 0; public var bottom: CGFloat = 0; public var trailing: CGFloat = 0;  public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {}; public init() {} }
public enum Edge: Int8, CaseIterable, Sendable { case top, leading, bottom, trailing
    public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let top = Set(rawValue: 1), leading = Set(rawValue: 2), bottom = Set(rawValue: 4), trailing = Set(rawValue: 8), horizontal = Set(rawValue: 10), vertical = Set(rawValue: 5), all = Set(rawValue: 15) } }
public enum HorizontalEdge: Int8, Sendable { case leading, trailing; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let leading = Set(rawValue: 1), trailing = Set(rawValue: 2), all = Set(rawValue: 3) } }
public enum VerticalEdge: Int8, Sendable { case top, bottom; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let top = Set(rawValue: 1), bottom = Set(rawValue: 2), all = Set(rawValue: 3) } }
public enum Axis: Int8, Sendable { case horizontal, vertical; public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let horizontal = Set(rawValue: 1), vertical = Set(rawValue: 2) } }
public struct HorizontalAlignment: Equatable, Sendable { public static let leading = HorizontalAlignment(), center = HorizontalAlignment(), trailing = HorizontalAlignment(), listRowSeparatorLeading = HorizontalAlignment(), listRowSeparatorTrailing = HorizontalAlignment() }
public struct VerticalAlignment: Equatable, Sendable { public static let top = VerticalAlignment(), center = VerticalAlignment(), bottom = VerticalAlignment(), firstTextBaseline = VerticalAlignment(), lastTextBaseline = VerticalAlignment() }
public struct Alignment: Equatable, Sendable { public init(horizontal: HorizontalAlignment, vertical: VerticalAlignment) {}; init() {}; public static let center = Alignment(), leading = Alignment(), trailing = Alignment(), top = Alignment(), bottom = Alignment(), topLeading = Alignment(), topTrailing = Alignment(), bottomLeading = Alignment(), bottomTrailing = Alignment(), leadingFirstTextBaseline = Alignment() }
public enum TextAlignment: CaseIterable, Sendable { case leading, center, trailing }
public struct Path: Equatable, Shape, Sendable {
    public init() {}; public init(_ r: CGRect) {}; public init(_ cb: (inout Path) -> ()) {}; public init(roundedRect: CGRect, cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {}; public init(ellipseIn: CGRect) {}
    public mutating func move(to: CGPoint) {}; public mutating func addLine(to: CGPoint) {}; public mutating func addLines(_ l: [CGPoint]) {}; public mutating func closeSubpath() {}
    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool, transform: CGAffineTransform = .identity) {}
    public mutating func addCurve(to: CGPoint, control1: CGPoint, control2: CGPoint) {}; public mutating func addQuadCurve(to: CGPoint, control: CGPoint) {}
    public mutating func addRect(_ r: CGRect, transform: CGAffineTransform = .identity) {}; public mutating func addEllipse(in: CGRect, transform: CGAffineTransform = .identity) {}; public mutating func addPath(_ p: Path, transform: CGAffineTransform = .identity) {}
    public mutating func addRoundedRect(in: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous) {}
    public var boundingRect: CGRect { .zero }; public var isEmpty: Bool { true }
    public func applying(_ t: CGAffineTransform) -> Path { self }; public func strokedPath(_ s: StrokeStyle) -> Path { self }; public func trimmedPath(from: CGFloat, to: CGFloat) -> Path { self }
    public func path(in rect: CGRect) -> Path { self }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path { self }
}
public enum RoundedCornerStyle: Sendable { case circular, continuous }
public struct FillStyle: Equatable, Sendable { public init(eoFill: Bool = false, antialiased: Bool = true) {} }
public protocol Shape: Sendable, View { nonisolated func path(in rect: CGRect) -> Path }
extension Shape { public var body: some View { EmptyView() }
    public nonisolated func fill<S: ShapeStyle>(_ s: S = .foreground, style: FillStyle = FillStyle()) -> some View & Shape { Rectangle() }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> some View & Shape { Rectangle() }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> some View & Shape { Rectangle() }
    public nonisolated func stroke(style: StrokeStyle) -> some Shape { self }; public nonisolated func stroke(lineWidth: CGFloat = 1) -> some Shape { self }
    public nonisolated func trim(from: CGFloat = 0, to: CGFloat = 1) -> some Shape { self }
    public nonisolated func rotation(_ a: Angle, anchor: UnitPoint = .center) -> some Shape { self }
}
public struct ForegroundStyle: ShapeStyle {}; extension ShapeStyle where Self == ForegroundStyle { public static var foreground: ForegroundStyle { ForegroundStyle() } }
public protocol InsettableShape: Shape { associatedtype InsetShape: InsettableShape; nonisolated func inset(by: CGFloat) -> InsetShape }
extension InsettableShape { public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> some View { Rectangle() }; public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> some View { Rectangle() } }
public struct Rectangle: InsettableShape { public nonisolated init() {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> Rectangle { self } }
public struct Circle: InsettableShape { public nonisolated init() {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> Circle { self } }
public struct Capsule: InsettableShape { public nonisolated init(style: RoundedCornerStyle = .continuous) {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> Capsule { self } }
public struct Ellipse: InsettableShape { public nonisolated init() {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> Ellipse { self } }
public struct RoundedRectangle: InsettableShape { public nonisolated init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> RoundedRectangle { self } }
public struct RectangleCornerRadii: Equatable, Sendable { public var topLeading: CGFloat = 0; public var bottomLeading: CGFloat = 0; public var bottomTrailing: CGFloat = 0; public var topTrailing: CGFloat = 0; public init(topLeading: CGFloat = 0, bottomLeading: CGFloat = 0, bottomTrailing: CGFloat = 0, topTrailing: CGFloat = 0) {} }
public struct UnevenRoundedRectangle: InsettableShape { public nonisolated init(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {}; public nonisolated init(topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0, topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous) {}; public nonisolated func path(in rect: CGRect) -> Path { Path() }; public nonisolated func inset(by: CGFloat) -> UnevenRoundedRectangle { self } }
public struct AnyShape: Shape { public nonisolated init<S: Shape>(_ s: S) {}; public nonisolated func path(in rect: CGRect) -> Path { Path() } }
extension Shape where Self == Rectangle { public static var rect: Rectangle { Rectangle() } }
extension Shape where Self == Circle { public static var circle: Circle { Circle() } }
extension Shape where Self == Capsule { public static var capsule: Capsule { Capsule() } }
// MARK: Canvas
public struct Canvas<Symbols: View>: _Prim { public init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) where Symbols == EmptyView {} }
public enum ColorRenderingMode: Sendable { case nonLinear, linear, extendedLinear }
public struct GraphicsContext {
    public struct Shading: Sendable { public static func color(_ c: Color) -> Shading { Shading() }; public static func style<S: ShapeStyle>(_ s: S) -> Shading { Shading() }; public static func linearGradient(_ g: Gradient, startPoint: CGPoint, endPoint: CGPoint) -> Shading { Shading() } }
    public func fill(_ p: Path, with: Shading, style: FillStyle = FillStyle()) {}
    public func stroke(_ p: Path, with: Shading, lineWidth: CGFloat = 1) {}; public func stroke(_ p: Path, with: Shading, style: StrokeStyle) {}
    public mutating func translateBy(x: CGFloat, y: CGFloat) {}; public mutating func rotate(by: Angle) {}; public mutating func scaleBy(x: CGFloat, y: CGFloat) {}
    public mutating func clip(to: Path, style: FillStyle = FillStyle()) {}
    public var opacity: Double { get { 1 } set {} }
    public struct ResolvedText { public func measure(in: CGSize) -> CGSize { .zero } }
    public func resolve(_ t: Text) -> ResolvedText { ResolvedText() }
    public func draw(_ t: ResolvedText, at: CGPoint, anchor: UnitPoint = .center) {}; public func draw(_ t: Text, at: CGPoint, anchor: UnitPoint = .center) {}
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows {}
}
// MARK: Layout
public struct VStack<Content: View>: _Prim { public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {} }
public struct HStack<Content: View>: _Prim { public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {} }
public struct ZStack<Content: View>: _Prim { public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {} }
public struct PinnedScrollableViews: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let sectionHeaders = PinnedScrollableViews(rawValue: 1), sectionFooters = PinnedScrollableViews(rawValue: 2) }
public struct LazyVStack<Content: View>: _Prim { public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> Content) {} }
public struct LazyHStack<Content: View>: _Prim { public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> Content) {} }
public struct GridItem: Sendable { public enum Size: Sendable { case fixed(CGFloat), flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity), adaptive(minimum: CGFloat, maximum: CGFloat = .infinity) }; public init(_ s: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {} }
public struct LazyVGrid<Content: View>: _Prim { public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> Content) {} }
public struct Grid<Content: View>: _Prim { public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {} }
public struct GridRow<Content: View>: _Prim { public init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> Content) {} }
public struct Spacer: _Prim { public init(minLength: CGFloat? = nil) {} }
public struct Divider: _Prim { public init() {} }
public struct GeometryProxy { public var size: CGSize { .zero }; public var safeAreaInsets: EdgeInsets { EdgeInsets() }; public func frame(in: some CoordinateSpaceProtocol) -> CGRect { .zero } }
public protocol CoordinateSpaceProtocol {}; public struct GlobalCoordinateSpace: CoordinateSpaceProtocol {}; public struct LocalCoordinateSpace: CoordinateSpaceProtocol {}
extension CoordinateSpaceProtocol where Self == GlobalCoordinateSpace { public static var global: GlobalCoordinateSpace { GlobalCoordinateSpace() } }
extension CoordinateSpaceProtocol where Self == LocalCoordinateSpace { public static var local: LocalCoordinateSpace { LocalCoordinateSpace() } }
public struct GeometryReader<Content: View>: _Prim { public init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) {} }
public struct ViewThatFits<Content: View>: _Prim { public init(in axes: Axis.Set = [.horizontal, .vertical], @ViewBuilder content: () -> Content) {} }
public struct ScrollView<Content: View>: _Prim { public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) {} }
public struct ScrollViewProxy { public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {} }
public struct ScrollViewReader<Content: View>: _Prim { public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) {} }
public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content> { init(_x: Int) {} }
extension ForEach: View where Content: View { public typealias Body = Never; public var body: Never { fatalError() } }
extension ForEach where Content: View {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) { self.init(_x: 0) }
    public init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(_x: 0) }
    public init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int { self.init(_x: 0) }
    public init<C: MutableCollection & RandomAccessCollection>(_ data: Binding<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content) where Data == LazyMapSequence<C.Indices, (C.Index, ID)>, C.Element: Identifiable, ID == C.Element.ID, C.Index: Hashable, C.Indices: RandomAccessCollection { self.init(_x: 0) }
}
public protocol DynamicViewContent: View {}
extension ForEach: DynamicViewContent where Content: View {}
extension DynamicViewContent { public func onDelete(perform: ((IndexSet) -> Void)?) -> some DynamicViewContent { self }; public func onMove(perform: ((IndexSet, Int) -> Void)?) -> some DynamicViewContent { self } }
// MARK: Zeit
public protocol TimelineSchedule { associatedtype Entries: Sequence where Entries.Element == Date }
public struct EveryMinuteTimelineSchedule: TimelineSchedule { public typealias Entries = [Date] }
public struct PeriodicTimelineSchedule: TimelineSchedule { public typealias Entries = [Date] }
extension TimelineSchedule where Self == EveryMinuteTimelineSchedule { public static var everyMinute: EveryMinuteTimelineSchedule { EveryMinuteTimelineSchedule() } }
extension TimelineSchedule where Self == PeriodicTimelineSchedule { public static func periodic(from: Date, by: TimeInterval) -> PeriodicTimelineSchedule { PeriodicTimelineSchedule() } }
public struct TimelineViewDefaultContext { public let date: Date }
public struct TimelineView<S: TimelineSchedule, Content> { init(_x: Int) {}; public typealias Context = TimelineViewDefaultContext }
extension TimelineView: View where Content: View { public typealias Body = Never; public var body: Never { fatalError() }; public init(_ s: S, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> Content) { self.init(_x: 0) } }
// MARK: Bedienelemente
public struct Image: _Prim, Equatable { public init(systemName: String) {}; public init(_ name: String, bundle: Bundle? = nil) {}; public init(uiImage: UIImage) {}; public init(systemName: String, variableValue: Double?) {}
    public enum Scale: Sendable { case small, medium, large }; public enum TemplateRenderingMode: Sendable { case template, original }; public enum Interpolation: Sendable { case none, low, medium, high }
    public func resizable(capInsets: EdgeInsets = EdgeInsets()) -> Image { self }; public func renderingMode(_ m: TemplateRenderingMode?) -> Image { self }; public func interpolation(_ i: Interpolation) -> Image { self }; public func symbolRenderingMode(_ m: SymbolRenderingMode?) -> Image { self } }
public struct SymbolRenderingMode: Sendable { public static let multicolor = SymbolRenderingMode(), monochrome = SymbolRenderingMode(), hierarchical = SymbolRenderingMode(), palette = SymbolRenderingMode() }
public struct Label<Title: View, Icon: View>: _Prim { public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) {} }
extension Label where Title == Text, Icon == Image { public init(_ k: LocalizedStringKey, image: String) { self.init(title: { Text(verbatim: "") }, icon: { Image("") }) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, image: String) { self.init(title: { Text(verbatim: "") }, icon: { Image("") }) }; public init(_ k: LocalizedStringKey, systemImage: String) { self.init(title: { Text(verbatim: "") }, icon: { Image("") }) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, systemImage: String) { self.init(title: { Text(verbatim: "") }, icon: { Image("") }) } }
public struct ButtonRole: Equatable, Sendable { public static let destructive = ButtonRole(), cancel = ButtonRole() }
public struct Button<Label: View>: _Prim { public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {}; public init(role: ButtonRole?, action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {} }
extension Button where Label == Text { public init(_ k: LocalizedStringKey, action: @escaping @MainActor () -> Void) { self.init(action: action) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, action: @escaping @MainActor () -> Void) { self.init(action: action) { Text(verbatim: "") } }
    public init(_ k: LocalizedStringKey, role: ButtonRole?, action: @escaping @MainActor () -> Void) { self.init(action: action) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, role: ButtonRole?, action: @escaping @MainActor () -> Void) { self.init(action: action) { Text(verbatim: "") } } }
extension Button where Label == SwiftUI.Label<Text, Image> { public init(_ k: LocalizedStringKey, systemImage: String, action: @escaping @MainActor () -> Void) { self.init(action: action) { SwiftUI.Label("", systemImage: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, systemImage: String, action: @escaping @MainActor () -> Void) { self.init(action: action) { SwiftUI.Label("", systemImage: "") } } }
public struct EditButton: _Prim { public init() {} }
public struct Toggle<Label: View>: _Prim { public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {} }
extension Toggle where Label == Text { public init(_ k: LocalizedStringKey, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(verbatim: "") } } }
public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: _Prim { public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {} }
extension Picker where Label == Text { public init(_ k: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(verbatim: "") } } }
public struct DatePickerComponents: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let hourAndMinute = DatePickerComponents(rawValue: 1), date = DatePickerComponents(rawValue: 2) }
public struct DatePicker<Label: View>: _Prim { public typealias Components = DatePickerComponents; init(_x: Int) {} }
extension DatePicker where Label == Text {
    public init(_ k: LocalizedStringKey, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) }
    public init(_ k: LocalizedStringKey, selection: Binding<Date>, in: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, in: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) }
    public init(_ k: LocalizedStringKey, selection: Binding<Date>, in: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, in: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) { self.init(_x: 0) } }
public struct TextField<Label: View>: _Prim { init(_x: Int) {} }
extension TextField where Label == Text { public init(_ k: LocalizedStringKey, text: Binding<String>) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, text: Binding<String>) { self.init(_x: 0) }
    public init(_ k: LocalizedStringKey, text: Binding<String>, axis: Axis) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, text: Binding<String>, axis: Axis) { self.init(_x: 0) }
    public init(_ k: LocalizedStringKey, text: Binding<String>, prompt: Text?) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, text: Binding<String>, prompt: Text?) { self.init(_x: 0) }
    public init(_ k: LocalizedStringKey, text: Binding<String>, prompt: Text?, axis: Axis) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, text: Binding<String>, prompt: Text?, axis: Axis) { self.init(_x: 0) }
    public init<F: ParseableFormatStyle>(_ k: LocalizedStringKey, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol, F: ParseableFormatStyle>(_ t: S, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(_x: 0) } }
public struct TextEditor: _Prim { public init(text: Binding<String>) {} }
public struct Stepper<Label: View>: _Prim { public init<V: Strideable>(value: Binding<V>, in: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {} }
extension Stepper where Label == Text { public init<V: Strideable>(_ k: LocalizedStringKey, value: Binding<V>, in: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: `in`, step: step) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol, V: Strideable>(_ t: S, value: Binding<V>, in: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: `in`, step: step) { Text(verbatim: "") } } }
public struct ProgressView<Label: View, CurrentValueLabel: View>: _Prim { init(_x: Int) {} }
extension ProgressView where CurrentValueLabel == EmptyView { public init() where Label == EmptyView { self.init(_x: 0) }; public init(_ k: LocalizedStringKey) where Label == Text { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S) where Label == Text { self.init(_x: 0) }; public init<V: BinaryFloatingPoint>(value: V?, total: V = 1.0) where Label == EmptyView { self.init(_x: 0) }
    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true) where Label == EmptyView { self.init(_x: 0) } }
extension ProgressView { public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { self.init(_x: 0) } }
public struct Gauge<Label: View, CurrentValueLabel: View, BoundsLabel: View, Marked: View>: _Prim { init(_x: Int) {} }
extension Gauge where BoundsLabel == EmptyView, Marked == EmptyView { public init<V: BinaryFloatingPoint>(value: V, in: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { self.init(_x: 0) } }
public protocol GaugeStyle {}; public struct AccessoryCircularGaugeStyle: GaugeStyle {}; extension GaugeStyle where Self == AccessoryCircularGaugeStyle { public static var accessoryCircular: AccessoryCircularGaugeStyle { AccessoryCircularGaugeStyle() } }
public struct AccessoryCircularCapacityGaugeStyle: GaugeStyle {}; extension GaugeStyle where Self == AccessoryCircularCapacityGaugeStyle { public static var accessoryCircularCapacity: AccessoryCircularCapacityGaugeStyle { AccessoryCircularCapacityGaugeStyle() } }
public struct Menu<Label: View, Content: View>: _Prim { public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}; public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, primaryAction: @escaping () -> Void) {} }
extension Menu where Label == Text { public init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(verbatim: "") } } }
public struct Link<Label: View>: _Prim { public init(destination: URL, @ViewBuilder label: () -> Label) {} }
extension Link where Label == Text { public init(_ k: LocalizedStringKey, destination: URL) { self.init(destination: destination) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, destination: URL) { self.init(destination: destination) { Text(verbatim: "") } } }
public protocol Transferable {}; extension String: Transferable {}; extension URL: Transferable {}; extension Data: Transferable {}
public struct SharePreview<I, C> { }
extension SharePreview where I == Never, C == Never { public init<S: StringProtocol>(_ t: S) {} }
public struct ShareLink<Data: RandomAccessCollection, PreviewImage, PreviewIcon, Label: View>: _Prim { init(_x: Int) {} }
extension ShareLink where PreviewImage == Never, PreviewIcon == Never { public init(item: String, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<String> { self.init(_x: 0) }; public init(item: URL, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<URL> { self.init(_x: 0) } }
public struct LabeledContent<Label, Content> { init(_x: Int) {} }
extension LabeledContent: View where Label: View, Content: View { public typealias Body = Never; public var body: Never { fatalError() }; public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { self.init(_x: 0) } }
extension LabeledContent where Label == Text, Content: View { public init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> Content) { self.init(_x: 0) } }
extension LabeledContent where Label == Text, Content == Text { public init<S: StringProtocol>(_ k: LocalizedStringKey, value: S) { self.init(_x: 0) }; @_disfavoredOverload public init<S1: StringProtocol, S2: StringProtocol>(_ t: S1, value: S2) { self.init(_x: 0) } }
public struct DisclosureGroup<Label: View, Content: View>: _Prim { public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {}; public init(isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {} }
extension DisclosureGroup where Label == Text { public init(_ k: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(verbatim: "") } } }
public struct ContentUnavailableView<Label: View, Description: View, Actions: View>: _Prim { public init(@ViewBuilder label: () -> Label, @ViewBuilder description: () -> Description = { EmptyView() }, @ViewBuilder actions: () -> Actions = { EmptyView() }) {} }
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView { public init(_ k: LocalizedStringKey, systemImage: String, description: Text? = nil) { self.init(label: { SwiftUI.Label("", systemImage: "") }, description: { description }, actions: { EmptyView() }) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, systemImage: String, description: Text? = nil) { self.init(label: { SwiftUI.Label("", systemImage: "") }, description: { description }, actions: { EmptyView() }) } }
// MARK: Listen
public struct Section<Parent, Content, Footer> { init(_x: Int) {} }
extension Section: View where Parent: View, Content: View, Footer: View { public typealias Body = Never; public var body: Never { fatalError() }; public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer) { self.init(_x: 0) } }
extension Section where Parent == EmptyView, Content: View, Footer: View { public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) { self.init(_x: 0) } }
extension Section where Parent: View, Content: View, Footer == EmptyView { public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(_x: 0) } }
extension Section where Parent == EmptyView, Content: View, Footer == EmptyView { public init(@ViewBuilder content: () -> Content) { self.init(_x: 0) } }
extension Section where Parent == Text, Content: View, Footer == EmptyView { public init(_ k: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(_x: 0) }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> Content) { self.init(_x: 0) } }
public struct List<SelectionValue: Hashable, Content: View>: _Prim { }
extension List where SelectionValue == Never { public init(@ViewBuilder content: () -> Content) {}; public init<D: RandomAccessCollection, R: View>(_ data: D, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, D.Element.ID, R>, D.Element: Identifiable {} }
public struct Form<Content: View>: _Prim { public init(@ViewBuilder content: () -> Content) {} }
@MainActor public protocol ListStyle {}; public struct InsetGroupedListStyle: ListStyle {}; public struct PlainListStyle: ListStyle {}; public struct GroupedListStyle: ListStyle {}
extension ListStyle where Self == InsetGroupedListStyle { public static var insetGrouped: InsetGroupedListStyle { InsetGroupedListStyle() } }; extension ListStyle where Self == PlainListStyle { public static var plain: PlainListStyle { PlainListStyle() } }
// MARK: Navigation
public struct NavigationPath { public init() {}; public mutating func append<V: Hashable>(_ v: V) {}; public mutating func removeLast(_ k: Int = 1) {}; public var isEmpty: Bool { true }; public var count: Int { 0 } }
public struct NavigationStack<Data, Root: View>: _Prim { init(_x: Int) {} }
extension NavigationStack { public init(@ViewBuilder root: () -> Root) where Data == NavigationPath { self.init(_x: 0) }; public init(path: Binding<Data>, @ViewBuilder root: () -> Root) where Data: MutableCollection, Data: RandomAccessCollection, Data: RangeReplaceableCollection, Data.Element: Hashable { self.init(_x: 0) }; public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath { self.init(_x: 0) } }
public struct NavigationLink<Label: View, Destination: View>: _Prim { public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {} }
extension NavigationLink where Destination == Never { public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) { fatalError() } }
extension NavigationLink where Label == Text { public init(_ k: LocalizedStringKey, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(verbatim: "") } }; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(verbatim: "") } } }
public struct TabView<SelectionValue: Hashable, Content: View>: _Prim { public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) {} }
public protocol TabContent<TabValue> { associatedtype TabValue: Hashable }
public struct Tab<Value: Hashable, Content: View, Label: View>: TabContent { public typealias TabValue = Value }
extension Tab { public init(value: Value, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {} }
extension Tab where Label == SwiftUI.Label<Text, Image> { public init(_ k: LocalizedStringKey, image: String, value: Value, @ViewBuilder content: () -> Content) {}; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, image: String, value: Value, @ViewBuilder content: () -> Content) {}; public init(_ k: LocalizedStringKey, systemImage: String, value: Value, @ViewBuilder content: () -> Content) {}; @_disfavoredOverload public init<S: StringProtocol>(_ t: S, systemImage: String, value: Value, @ViewBuilder content: () -> Content) {} }
@resultBuilder public struct TabContentBuilder<V: Hashable> { public static func buildExpression<C: TabContent>(_ c: C) -> C where C.TabValue == V { c }; public static func buildBlock<each C: TabContent>(_ c: repeat each C) -> _Tabs<V> { _Tabs() } }
public struct _Tabs<V: Hashable>: TabContent { public typealias TabValue = V }
extension TabView where Content == EmptyView { public init<C: TabContent>(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C) where C.TabValue == SelectionValue {} }
// MARK: Toolbar
public protocol ToolbarContent {}; public struct ToolbarItemPlacement: Sendable { public static let automatic = ToolbarItemPlacement(), cancellationAction = ToolbarItemPlacement(), confirmationAction = ToolbarItemPlacement(), topBarLeading = ToolbarItemPlacement(), topBarTrailing = ToolbarItemPlacement(), principal = ToolbarItemPlacement(), keyboard = ToolbarItemPlacement(), bottomBar = ToolbarItemPlacement(), primaryAction = ToolbarItemPlacement() }
public struct ToolbarItem<ID, Content: View>: ToolbarContent { }
extension ToolbarItem where ID == () { public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {} }
public struct ToolbarItemGroup<Content: View>: ToolbarContent { public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {} }
public struct _TupleToolbar: ToolbarContent {}
@resultBuilder public struct ToolbarContentBuilder { public static func buildExpression<C: ToolbarContent>(_ c: C) -> C { c }; public static func buildBlock<C: ToolbarContent>(_ c: C) -> C { c }; public static func buildBlock<each C: ToolbarContent>(_ c: repeat each C) -> _TupleToolbar { _TupleToolbar() }
    public static func buildIf<C: ToolbarContent>(_ c: C?) -> C? { c }; public static func buildEither<A: ToolbarContent, B: ToolbarContent>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent() }; public static func buildEither<A: ToolbarContent, B: ToolbarContent>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent() } }
extension ToolbarContentBuilder { public static func buildLimitedAvailability(_ content: any ToolbarContent) -> some ToolbarContent { _TupleToolbar() } }
extension ToolbarContent { @available(iOS 26.0, *) public nonisolated func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent { _TupleToolbar() } }
extension Optional: ToolbarContent where Wrapped: ToolbarContent {}; extension _ConditionalContent: ToolbarContent where A: ToolbarContent, B: ToolbarContent {}
public struct ToolbarPlacement: Sendable { public static let automatic = ToolbarPlacement(), navigationBar = ToolbarPlacement(), tabBar = ToolbarPlacement(), bottomBar = ToolbarPlacement() }
public enum Visibility: Hashable, CaseIterable, Sendable { case automatic, visible, hidden }
// MARK: Stile
@MainActor public protocol ButtonStyle { associatedtype Body: View; @ViewBuilder func makeBody(configuration: Configuration) -> Body; typealias Configuration = ButtonStyleConfiguration }
public struct ButtonStyleConfiguration { public struct Label: _Prim {}; public let role: ButtonRole?; public let label: Label; public let isPressed: Bool }
@MainActor public protocol PrimitiveButtonStyle {}
public struct PlainButtonStyle: PrimitiveButtonStyle { public init() {} }; public struct BorderedButtonStyle: PrimitiveButtonStyle {}; public struct BorderedProminentButtonStyle: PrimitiveButtonStyle {}; public struct BorderlessButtonStyle: PrimitiveButtonStyle {}
extension PrimitiveButtonStyle where Self == PlainButtonStyle { public static var plain: PlainButtonStyle { PlainButtonStyle() } }; extension PrimitiveButtonStyle where Self == BorderedButtonStyle { public static var bordered: BorderedButtonStyle { BorderedButtonStyle() } }; extension PrimitiveButtonStyle where Self == BorderedProminentButtonStyle { public static var borderedProminent: BorderedProminentButtonStyle { BorderedProminentButtonStyle() } }; extension PrimitiveButtonStyle where Self == BorderlessButtonStyle { public static var borderless: BorderlessButtonStyle { BorderlessButtonStyle() } }
@MainActor public protocol ToggleStyle { associatedtype Body: View; @ViewBuilder func makeBody(configuration: Configuration) -> Body; typealias Configuration = ToggleStyleConfiguration }
public struct ToggleStyleConfiguration { public struct Label: _Prim {}; public let label: Label; @Binding public var isOn: Bool }
public struct SwitchToggleStyle: ToggleStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { EmptyView() } }; extension ToggleStyle where Self == SwitchToggleStyle { public static var `switch`: SwitchToggleStyle { SwitchToggleStyle() } }
@MainActor public protocol PickerStyle {}; public struct SegmentedPickerStyle: PickerStyle {}; public struct MenuPickerStyle: PickerStyle {}; public struct InlinePickerStyle: PickerStyle {}; public struct NavigationLinkPickerStyle: PickerStyle {}
extension PickerStyle where Self == SegmentedPickerStyle { public static var segmented: SegmentedPickerStyle { SegmentedPickerStyle() } }; extension PickerStyle where Self == MenuPickerStyle { public static var menu: MenuPickerStyle { MenuPickerStyle() } }; extension PickerStyle where Self == InlinePickerStyle { public static var inline: InlinePickerStyle { InlinePickerStyle() } }; extension PickerStyle where Self == NavigationLinkPickerStyle { public static var navigationLink: NavigationLinkPickerStyle { NavigationLinkPickerStyle() } }
@MainActor public protocol DatePickerStyle {}; public struct GraphicalDatePickerStyle: DatePickerStyle {}; public struct CompactDatePickerStyle: DatePickerStyle {}; extension DatePickerStyle where Self == GraphicalDatePickerStyle { public static var graphical: GraphicalDatePickerStyle { GraphicalDatePickerStyle() } }; extension DatePickerStyle where Self == CompactDatePickerStyle { public static var compact: CompactDatePickerStyle { CompactDatePickerStyle() } }
@MainActor public protocol LabelStyle {}; public struct TitleAndIconLabelStyle: LabelStyle {}; public struct IconOnlyLabelStyle: LabelStyle {}; public struct TitleOnlyLabelStyle: LabelStyle {}; extension LabelStyle where Self == TitleAndIconLabelStyle { public static var titleAndIcon: TitleAndIconLabelStyle { TitleAndIconLabelStyle() } }; extension LabelStyle where Self == IconOnlyLabelStyle { public static var iconOnly: IconOnlyLabelStyle { IconOnlyLabelStyle() } }; extension LabelStyle where Self == TitleOnlyLabelStyle { public static var titleOnly: TitleOnlyLabelStyle { TitleOnlyLabelStyle() } }
@MainActor public protocol TextFieldStyle {}; public struct PlainTextFieldStyle: TextFieldStyle {}; public struct RoundedBorderTextFieldStyle: TextFieldStyle {}; extension TextFieldStyle where Self == PlainTextFieldStyle { public static var plain: PlainTextFieldStyle { PlainTextFieldStyle() } }; extension TextFieldStyle where Self == RoundedBorderTextFieldStyle { public static var roundedBorder: RoundedBorderTextFieldStyle { RoundedBorderTextFieldStyle() } }
@MainActor public protocol ProgressViewStyle {}; public struct LinearProgressViewStyle: ProgressViewStyle { public init() {} }; public struct CircularProgressViewStyle: ProgressViewStyle { public init() {} }; extension ProgressViewStyle where Self == LinearProgressViewStyle { public static var linear: LinearProgressViewStyle { LinearProgressViewStyle() } }; extension ProgressViewStyle where Self == CircularProgressViewStyle { public static var circular: CircularProgressViewStyle { CircularProgressViewStyle() } }
@MainActor public protocol TabViewStyle {}; public struct PageTabViewStyle: TabViewStyle { public enum IndexDisplayMode: Sendable { case automatic, always, never } }; extension TabViewStyle where Self == PageTabViewStyle { public static func page(indexDisplayMode: PageTabViewStyle.IndexDisplayMode) -> PageTabViewStyle { PageTabViewStyle() } }
@MainActor public protocol IndexViewStyle {}; public struct PageIndexViewStyle: IndexViewStyle { public enum BackgroundDisplayMode: Sendable { case automatic, interactive, always, never } }; extension IndexViewStyle where Self == PageIndexViewStyle { public static func page(backgroundDisplayMode: PageIndexViewStyle.BackgroundDisplayMode) -> PageIndexViewStyle { PageIndexViewStyle() } }
@MainActor public protocol MenuStyle {}
public enum ControlSize: CaseIterable, Sendable { case mini, small, regular, large, extraLarge }
// MARK: Animation, Gesten, Barrierefreiheit
public struct Animation: Equatable, Sendable { public static let `default` = Animation(), easeInOut = Animation(), easeOut = Animation(), easeIn = Animation(), linear = Animation(), spring = Animation(), snappy = Animation(), bouncy = Animation(), smooth = Animation(); public static func easeInOut(duration: Double) -> Animation { Animation() }; public static func easeOut(duration: Double) -> Animation { Animation() }; public static func linear(duration: Double) -> Animation { Animation() }; public static func spring(duration: Double = 0.5, bounce: Double = 0.0, blendDuration: Double = 0) -> Animation { Animation() }; public static func snappy(duration: Double = 0.5, extraBounce: Double = 0) -> Animation { Animation() }; public func repeatForever(autoreverses: Bool = true) -> Animation { self }; public static func timingCurve(_ p1x: Double, _ p1y: Double, _ p2x: Double, _ p2y: Double, duration: TimeInterval = 0.35) -> Animation { Animation() }; public func delay(_ d: Double) -> Animation { self }; public func speed(_ d: Double) -> Animation { self } }
@discardableResult public func withAnimation<R>(_ a: Animation? = .default, _ body: () throws -> R) rethrows -> R { try body() }
public struct AnyTransition { public static let opacity = AnyTransition(), slide = AnyTransition(), identity = AnyTransition(), scale = AnyTransition(); public static func move(edge: Edge) -> AnyTransition { AnyTransition() }; public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { AnyTransition() }; public func combined(with: AnyTransition) -> AnyTransition { self }; public static func asymmetric(insertion: AnyTransition, removal: AnyTransition) -> AnyTransition { AnyTransition() } }
public protocol SymbolEffect {}; public protocol ContentTransitionSymbolEffect {}; public struct ReplaceSymbolEffect: ContentTransitionSymbolEffect, SymbolEffect {}; extension ContentTransitionSymbolEffect where Self == ReplaceSymbolEffect { public static var replace: ReplaceSymbolEffect { ReplaceSymbolEffect() } }
public protocol IndefiniteSymbolEffect {}; public protocol DiscreteSymbolEffect {}; public struct PulseSymbolEffect: IndefiniteSymbolEffect, DiscreteSymbolEffect, SymbolEffect {}; extension SymbolEffect where Self == PulseSymbolEffect { public static var pulse: PulseSymbolEffect { PulseSymbolEffect() } }; public struct BounceSymbolEffect: DiscreteSymbolEffect, SymbolEffect {}; extension SymbolEffect where Self == BounceSymbolEffect { public static var bounce: BounceSymbolEffect { BounceSymbolEffect() } }
public struct ContentTransition: Equatable, Sendable { public static let opacity = ContentTransition(), identity = ContentTransition(), interpolate = ContentTransition(); public static func symbolEffect<T: ContentTransitionSymbolEffect & SymbolEffect>(_ t: T) -> ContentTransition { ContentTransition() }; public static func numericText(countsDown: Bool = false) -> ContentTransition { ContentTransition() }; public static func numericText(value: Double) -> ContentTransition { ContentTransition() } }
@MainActor public protocol Gesture<Value> { associatedtype Value }
public struct TapGesture: Gesture { public typealias Value = (); public init(count: Int = 1) {} }
public struct LongPressGesture: Gesture { public typealias Value = Bool; public init(minimumDuration: Double = 0.5) {} }
public struct DragGesture: Gesture { public struct Value: Equatable, Sendable { public var translation: CGSize; public var location: CGPoint; public var startLocation: CGPoint; public var predictedEndTranslation: CGSize }; public init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local) {} }
public struct _EndedGesture<V>: Gesture { public typealias Value = V }
extension Gesture { public func onEnded(_ a: @escaping (Value) -> Void) -> _EndedGesture<Value> { _EndedGesture() }; public func onChanged(_ a: @escaping (Value) -> Void) -> _EndedGesture<Value> { _EndedGesture() } }
public struct AccessibilityTraits: SetAlgebra, Sendable { public typealias Element = AccessibilityTraits; public typealias ArrayLiteralElement = AccessibilityTraits; public init() {}; public static let isSelected = AccessibilityTraits(), isButton = AccessibilityTraits(), isHeader = AccessibilityTraits(), isTabBar = AccessibilityTraits(), isModal = AccessibilityTraits(), isImage = AccessibilityTraits(), updatesFrequently = AccessibilityTraits(), isToggle = AccessibilityTraits()
    public func contains(_ m: AccessibilityTraits) -> Bool { false }; public func union(_ o: AccessibilityTraits) -> AccessibilityTraits { self }; public func intersection(_ o: AccessibilityTraits) -> AccessibilityTraits { self }; public func symmetricDifference(_ o: AccessibilityTraits) -> AccessibilityTraits { self }; public mutating func insert(_ m: AccessibilityTraits) -> (inserted: Bool, memberAfterInsert: AccessibilityTraits) { (true, m) }; public mutating func remove(_ m: AccessibilityTraits) -> AccessibilityTraits? { nil }; public mutating func update(with: AccessibilityTraits) -> AccessibilityTraits? { nil }; public mutating func formUnion(_ o: AccessibilityTraits) {}; public mutating func formIntersection(_ o: AccessibilityTraits) {}; public mutating func formSymmetricDifference(_ o: AccessibilityTraits) {} }
public struct AccessibilityChildBehavior: Hashable, Sendable { public static let ignore = AccessibilityChildBehavior(), contain = AccessibilityChildBehavior(), combine = AccessibilityChildBehavior() }
public struct AccessibilityActionKind: Equatable, Sendable { public static let `default` = AccessibilityActionKind(), escape = AccessibilityActionKind(), magicTap = AccessibilityActionKind() }
public struct SensoryFeedback: Equatable, Sendable { public static let success = SensoryFeedback(), selection = SensoryFeedback(), impact = SensoryFeedback(), warning = SensoryFeedback(), error = SensoryFeedback() }
public struct PresentationDetent: Hashable, Sendable { public static let medium = PresentationDetent(), large = PresentationDetent(); public static func fraction(_ f: CGFloat) -> PresentationDetent { PresentationDetent() }; public static func height(_ h: CGFloat) -> PresentationDetent { PresentationDetent() } }
public struct SubmitLabel: Sendable { public static let done = SubmitLabel(), next = SubmitLabel(), go = SubmitLabel(), search = SubmitLabel(), send = SubmitLabel(), `return` = SubmitLabel() }
public struct SubmitTriggers: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let text = SubmitTriggers(rawValue: 1), search = SubmitTriggers(rawValue: 2) }
public struct TextInputAutocapitalization: Sendable { public static var never: TextInputAutocapitalization { TextInputAutocapitalization() }; public static var sentences: TextInputAutocapitalization { TextInputAutocapitalization() }; public static var words: TextInputAutocapitalization { TextInputAutocapitalization() } }
public struct ScrollDismissesKeyboardMode: Sendable { public static let immediately = ScrollDismissesKeyboardMode(), interactively = ScrollDismissesKeyboardMode(), automatic = ScrollDismissesKeyboardMode(), never = ScrollDismissesKeyboardMode() }
public struct SearchFieldPlacement: Sendable { public static let automatic = SearchFieldPlacement(), navigationBarDrawer = SearchFieldPlacement(), toolbar = SearchFieldPlacement(); public enum NavigationBarDrawerDisplayMode: Sendable { case automatic, always }; public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> SearchFieldPlacement { SearchFieldPlacement() } }
public struct SafeAreaRegions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let all = SafeAreaRegions(rawValue: 7), container = SafeAreaRegions(rawValue: 1), keyboard = SafeAreaRegions(rawValue: 2) }
public enum BlendMode: Sendable { case normal, multiply, screen, overlay, plusLighter, destinationOut }
public enum ContentMode: Hashable, CaseIterable, Sendable { case fit, fill }
public struct ContentShapeKinds: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let interaction = ContentShapeKinds(rawValue: 1), contextMenuPreview = ContentShapeKinds(rawValue: 2) }
public struct NavigationBarItem: Sendable { public enum TitleDisplayMode: Sendable { case automatic, inline, large } }
public protocol FileDocument { static var readableContentTypes: [UTType] { get }; static var writableContentTypes: [UTType] { get }; init(configuration: ReadConfiguration) throws; func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper; typealias ReadConfiguration = FileDocumentReadConfiguration; typealias WriteConfiguration = FileDocumentWriteConfiguration }
extension FileDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }
public struct FileDocumentReadConfiguration { public let contentType: UTType; public let file: FileWrapper }; public struct FileDocumentWriteConfiguration { public let contentType: UTType; public let existingFile: FileWrapper? }
public final class FileWrapper { public init(regularFileWithContents: Data) {}; public var regularFileContents: Data? { nil } }
@MainActor public protocol UIViewRepresentable: View where Body == Never { associatedtype UIViewType: UIView; associatedtype Coordinator = Void; func makeUIView(context: Context) -> UIViewType; func updateUIView(_ uiView: UIViewType, context: Context); func makeCoordinator() -> Coordinator; typealias Context = UIViewRepresentableContext<Self> }
extension UIViewRepresentable where Coordinator == Void { public func makeCoordinator() -> Void {} }
extension UIViewRepresentable { public var body: Never { fatalError() } }
@MainActor public struct UIViewRepresentableContext<R: UIViewRepresentable> { public let coordinator: R.Coordinator }
public struct Transaction { public init() {}; public init(animation: Animation?) {}; public var animation: Animation?; public var disablesAnimations = false }
public func withTransaction<Result>(_ transaction: Transaction, _ body: () throws -> Result) rethrows -> Result { try body() }
@MainActor public protocol UIViewControllerRepresentable: View where Body == Never { associatedtype UIViewControllerType: UIViewController; associatedtype Coordinator = Void; func makeUIViewController(context: Context) -> UIViewControllerType; func updateUIViewController(_ vc: UIViewControllerType, context: Context); func makeCoordinator() -> Coordinator; typealias Context = UIViewControllerRepresentableContext<Self> }
extension UIViewControllerRepresentable where Coordinator == Void { public func makeCoordinator() -> Void {} }
extension UIViewControllerRepresentable { public var body: Never { fatalError() } }
@MainActor public struct UIViewControllerRepresentableContext<R: UIViewControllerRepresentable> { public let coordinator: R.Coordinator }
@MainActor open class UIHostingController<Content: View>: UIViewController { public init(rootView: Content) { self.rootView = rootView; super.init() }; public required init?(coder: NSCoder) { fatalError() }; public var rootView: Content }
public struct PreferredColorSchemeKey {}
public protocol PreferenceKey { associatedtype Value; static var defaultValue: Value { get }; static func reduce(value: inout Value, nextValue: () -> Value) }
public struct ProposedViewSize: Equatable, Sendable { public var width: CGFloat?; public var height: CGFloat?; public static let unspecified = ProposedViewSize(), zero = ProposedViewSize(), infinity = ProposedViewSize() }
public protocol Layout: Sendable { associatedtype Cache = Void; typealias Subviews = LayoutSubviews; func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize; func placeSubviews(in: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) }
extension Layout { @MainActor public func callAsFunction<V: View>(@ViewBuilder _ content: () -> V) -> some View { EmptyView() } }
public struct LayoutSubviews: RandomAccessCollection { public typealias Element = LayoutSubview; public var startIndex: Int { 0 }; public var endIndex: Int { 0 }; public subscript(i: Int) -> LayoutSubview { LayoutSubview() } }
public struct LayoutSubview { public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { .zero }; public func place(at: CGPoint, anchor: UnitPoint = .topLeading, proposal: ProposedViewSize) {} }
