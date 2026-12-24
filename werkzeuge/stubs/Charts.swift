import Foundation
import SwiftUI
public protocol Plottable { associatedtype PrimitivePlottable = Self }
extension String: Plottable {}; extension Date: Plottable {}; extension Int: Plottable {}; extension Double: Plottable {}
public struct PlottableValue<V> { public static func value(_ l: LocalizedStringKey, _ v: V) -> PlottableValue<V> { PlottableValue() }; @_disfavoredOverload public static func value<S: StringProtocol>(_ l: S, _ v: V) -> PlottableValue<V> { PlottableValue() } }
extension PlottableValue where V == Date { public static func value(_ l: LocalizedStringKey, _ v: Date, unit: Calendar.Component, calendar: Calendar = .current) -> PlottableValue<Date> { PlottableValue() }; @_disfavoredOverload public static func value<S: StringProtocol>(_ l: S, _ v: Date, unit: Calendar.Component, calendar: Calendar = .current) -> PlottableValue<Date> { PlottableValue() } }
@MainActor public protocol ChartContent {}
public struct _CC: ChartContent {}
public struct MarkDimension: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral { public init(floatLiteral: Double) {}; public init(integerLiteral: Int) {}; public static func fixed(_ v: CGFloat) -> MarkDimension { 0 }; public static func ratio(_ v: CGFloat) -> MarkDimension { 0 }; public static let automatic: MarkDimension = 0 }
public struct BarMark: ChartContent { public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic, stacking: Int = 0) {} }
extension BarMark { public init<X, Y>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) {}; public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) {} }
public struct LineMark: ChartContent { public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) {}; public init<X, Y, S>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) {} }
public struct PointMark: ChartContent { public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) {} }
public struct AreaMark: ChartContent { public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) {} }
public struct RuleMark: ChartContent { public init<X>(x: PlottableValue<X>) {}; public init<Y>(y: PlottableValue<Y>) {} }
public enum InterpolationMethod: Sendable { case linear, monotone, catmullRom, stepCenter }
public struct AnnotationPosition: Sendable { public static let top = AnnotationPosition(), trailing = AnnotationPosition(), overlay = AnnotationPosition(), automatic = AnnotationPosition(), leading = AnnotationPosition(), bottom = AnnotationPosition() }
public struct AnnotationOverflowResolution { public struct Strategy { public static func fit(to: Int) -> Strategy { Strategy() }; public static var disabled: Strategy { Strategy() }; public static var automatic: Strategy { Strategy() }; public static var chart: Int { 0 }; public static func fit(to: Fit) -> Strategy { Strategy() }; public enum Fit { case chart, plot } }; public init(x: Strategy = .automatic, y: Strategy = .automatic) {}; public static let automatic = AnnotationOverflowResolution() }
extension ChartContent {
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some ChartContent { _CC() }; public func foregroundStyle<D>(by: PlottableValue<D>) -> some ChartContent { _CC() }
    public func cornerRadius(_ r: CGFloat) -> some ChartContent { _CC() }; public func lineStyle(_ s: StrokeStyle) -> some ChartContent { _CC() }; public func interpolationMethod(_ m: InterpolationMethod) -> some ChartContent { _CC() }; public func opacity(_ o: Double) -> some ChartContent { _CC() }; public func symbolSize(_ s: CGFloat) -> some ChartContent { _CC() }; public func symbol(_ s: Int) -> some ChartContent { _CC() }; public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { _CC() }; public func zIndex(_ z: Double) -> some ChartContent { _CC() }
    public func clipShape(_ s: some Shape, style: FillStyle = FillStyle()) -> some ChartContent { _CC() }
    public func position<D>(by: PlottableValue<D>, axis: Axis? = nil, span: MarkDimension = .automatic) -> some ChartContent { _CC() }
    public func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, overflowResolution: AnnotationOverflowResolution? = nil, @ViewBuilder content: () -> C) -> some ChartContent { _CC() }
    public func accessibilityLabel(_ s: LocalizedStringKey) -> some ChartContent { _CC() }; @_disfavoredOverload public func accessibilityLabel<S: StringProtocol>(_ s: S) -> some ChartContent { _CC() }; public func accessibilityValue(_ s: LocalizedStringKey) -> some ChartContent { _CC() }; @_disfavoredOverload public func accessibilityValue<S: StringProtocol>(_ s: S) -> some ChartContent { _CC() }; public func accessibilityHidden(_ b: Bool) -> some ChartContent { _CC() }
}
extension Optional: ChartContent where Wrapped: ChartContent {}
extension ForEach: ChartContent where Content: ChartContent {}
extension ForEach where Content: ChartContent { public init(_ d: Data, @ChartContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { fatalError() }; public init(_ d: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> Content) { fatalError() } }
@MainActor @resultBuilder public struct ChartContentBuilder { public static func buildExpression<C: ChartContent>(_ c: C) -> C { c }; public static func buildBlock() -> _CC { _CC() }; public static func buildBlock<C: ChartContent>(_ c: C) -> C { c }; public static func buildBlock<each C: ChartContent>(_ c: repeat each C) -> _CC { _CC() }; public static func buildIf<C: ChartContent>(_ c: C?) -> C? { c }; public static func buildEither<A: ChartContent>(first: A) -> _CC { _CC() }; public static func buildEither<A: ChartContent>(second: A) -> _CC { _CC() } }
public struct Chart<C: ChartContent>: View { public init(@ChartContentBuilder content: () -> C) {}; public init<D: RandomAccessCollection, X: ChartContent>(_ d: D, @ChartContentBuilder content: @escaping (D.Element) -> X) where D.Element: Identifiable, C == _CC {}; public var body: some View { EmptyView() } }
@MainActor public protocol AxisContent {}; public struct _AC: AxisContent {}
@MainActor public protocol AxisMark {}; public struct _AM: AxisMark {}
@MainActor @resultBuilder public struct AxisMarkBuilder { public static func buildExpression<C: AxisMark>(_ c: C) -> C { c }; public static func buildBlock<each C: AxisMark>(_ c: repeat each C) -> _AM { _AM() }; public static func buildIf<C: AxisMark>(_ c: C?) -> _AM { _AM() }; public static func buildEither<A: AxisMark>(first: A) -> _AM { _AM() }; public static func buildEither<A: AxisMark>(second: A) -> _AM { _AM() } }
@MainActor @resultBuilder public struct AxisContentBuilder { public static func buildExpression<C: AxisContent>(_ c: C) -> C { c }; public static func buildBlock<each C: AxisContent>(_ c: repeat each C) -> _AC { _AC() } }
public struct AxisValue { public func `as`<T>(_ t: T.Type) -> T? { nil }; public var index: Int { 0 }; public var count: Int { 0 } }
public struct AxisMarkValues { public static func automatic(desiredCount: Int? = nil) -> AxisMarkValues { AxisMarkValues() }; public static var automatic: AxisMarkValues { AxisMarkValues() }; public static func stride(by: Calendar.Component, count: Int = 1) -> AxisMarkValues { AxisMarkValues() } }
public struct AxisMarkPosition: Sendable { public static let automatic = AxisMarkPosition(), leading = AxisMarkPosition(), trailing = AxisMarkPosition(), bottom = AxisMarkPosition(), top = AxisMarkPosition() }
public struct AxisMarks<C>: AxisContent { public init(position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping (AxisValue) -> C) {}; public init<V>(position: AxisMarkPosition = .automatic, values: [V], @AxisMarkBuilder content: @escaping (AxisValue) -> C) {} }
public struct AxisGridLine: AxisMark { public init(centered: Bool? = nil, stroke: StrokeStyle? = nil) {}; public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some AxisMark { _AM() } }
public struct AxisTick: AxisMark { public init(centered: Bool? = nil, stroke: StrokeStyle? = nil) {}; public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some AxisMark { _AM() } }
public struct AxisValueLabel: AxisMark { public init<C: View>(centered: Bool? = nil, @ViewBuilder content: () -> C) {}; public init(centered: Bool? = nil) {}; public init<S: StringProtocol>(_ s: S, centered: Bool? = nil) {}; public init<F: FormatStyle>(format: F, centered: Bool? = nil) {}; public func font(_ f: Font?) -> AxisValueLabel { self }; public func foregroundStyle<S: ShapeStyle>(_ s: S) -> AxisValueLabel { self } }
public struct ChartScale {}
extension View {
    public nonisolated func chartXAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { self }; public nonisolated func chartYAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { self }
    public nonisolated func chartXAxis(_ v: Visibility) -> some View { self }; public nonisolated func chartYAxis(_ v: Visibility) -> some View { self }; public nonisolated func chartLegend(_ v: Visibility) -> some View { self }
    public nonisolated func chartXScale<D>(domain: ClosedRange<D>) -> some View { self }; public nonisolated func chartYScale<D>(domain: ClosedRange<D>) -> some View { self }; public nonisolated func chartXScale<D>(domain: [D]) -> some View { self }; public nonisolated func chartYScale<D>(domain: [D]) -> some View { self }
    public nonisolated func chartXSelection<P>(value: Binding<P?>) -> some View { self }; public nonisolated func chartYSelection<P>(value: Binding<P?>) -> some View { self }
    public nonisolated func chartForegroundStyleScale<D>(_ m: KeyValuePairs<D, Color>) -> some View { self }; public nonisolated func chartForegroundStyleScale<D>(domain: [D], range: [Color]) -> some View { self }
    public nonisolated func chartPlotStyle<V: View>(@ViewBuilder content: @escaping (_ViewModifier_Content<_Plot>) -> V) -> some View { self }
}
public struct _Plot: ViewModifier { public func body(content: Content) -> some View { EmptyView() } }
