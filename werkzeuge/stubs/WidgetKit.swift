import Foundation
import SwiftUI
import AppIntents
import ActivityKit
public final class WidgetCenter: @unchecked Sendable { public static let shared = WidgetCenter(); public func reloadAllTimelines() {}; public func reloadTimelines(ofKind: String) {} }
public enum WidgetFamily: Int, Sendable, CaseIterable, Hashable { case systemSmall, systemMedium, systemLarge, systemExtraLarge, accessoryCircular, accessoryRectangular, accessoryInline }
public protocol TimelineEntry { var date: Date { get }; var relevance: TimelineEntryRelevance? { get } }
extension TimelineEntry { public var relevance: TimelineEntryRelevance? { nil } }
public struct TimelineEntryRelevance: Sendable { public init(score: Float, duration: TimeInterval = 0) {} }
public struct TimelineReloadPolicy: Equatable, Sendable { public static let atEnd = TimelineReloadPolicy(), never = TimelineReloadPolicy(); public static func after(_ d: Date) -> TimelineReloadPolicy { TimelineReloadPolicy() } }
public struct Timeline<E: TimelineEntry> { public init(entries: [E], policy: TimelineReloadPolicy) {} }
public struct TimelineProviderContext { public var isPreview: Bool { false }; public var family: WidgetFamily { .systemSmall }; public var displaySize: CGSize { .zero } }
public protocol TimelineProvider { associatedtype Entry: TimelineEntry; typealias Context = TimelineProviderContext; func placeholder(in: Context) -> Entry; func getSnapshot(in: Context, completion: @escaping @Sendable (Entry) -> Void); func getTimeline(in: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void) }
public protocol AppIntentTimelineProvider { associatedtype Entry: TimelineEntry; associatedtype Intent: WidgetConfigurationIntent; typealias Context = TimelineProviderContext; func placeholder(in: Context) -> Entry; func snapshot(for: Intent, in: Context) async -> Entry; func timeline(for: Intent, in: Context) async -> Timeline<Entry> }
@MainActor public protocol WidgetConfiguration { associatedtype Body: WidgetConfiguration; var body: Body { get } }
extension Never: WidgetConfiguration {}
@MainActor public protocol Widget { associatedtype Body: WidgetConfiguration; init(); var body: Body { get } }
extension WidgetConfiguration { public func configurationDisplayName(_ s: LocalizedStringKey) -> some WidgetConfiguration { self }; @_disfavoredOverload public func configurationDisplayName<S: StringProtocol>(_ s: S) -> some WidgetConfiguration { self }; public func description(_ s: LocalizedStringKey) -> some WidgetConfiguration { self }; @_disfavoredOverload public func description<S: StringProtocol>(_ s: S) -> some WidgetConfiguration { self }; public func supportedFamilies(_ f: [WidgetFamily]) -> some WidgetConfiguration { self }; public func contentMarginsDisabled() -> some WidgetConfiguration { self } }
public struct StaticConfiguration<Content: View>: WidgetConfiguration { public var body: Never { fatalError() }; public init<P: TimelineProvider>(kind: String, provider: P, @ViewBuilder content: @escaping (P.Entry) -> Content) {} }
public struct AppIntentConfiguration<Intent: WidgetConfigurationIntent, Content: View>: WidgetConfiguration { public var body: Never { fatalError() }; public init<P: AppIntentTimelineProvider>(kind: String, intent: Intent.Type = Intent.self, provider: P, @ViewBuilder content: @escaping (P.Entry) -> Content) where Intent == P.Intent {} }
@MainActor public protocol WidgetBundle { associatedtype Body: Widget; init(); @WidgetBundleBuilder var body: Body { get } }
extension WidgetBundle { public static func main() {} }
public struct _W: Widget { public init() {}; public var body: some WidgetConfiguration { StaticConfiguration<EmptyView>(_x: 0) } }
extension StaticConfiguration { init(_x: Int) {} }
@resultBuilder public struct WidgetBundleBuilder { @MainActor public static func buildBlock<each C: Widget>(_ c: repeat each C) -> _W { _W() } }
extension View { public nonisolated func widgetURL(_ u: URL?) -> some View { self }; public nonisolated func widgetAccentable(_ b: Bool = true) -> some View { self }; public nonisolated func containerBackground<V: View>(for: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }; public nonisolated func containerBackground<S: ShapeStyle>(_ s: S, for: ContainerBackgroundPlacement) -> some View { self }; public nonisolated func invalidatableContent(_ b: Bool = true) -> some View { self } }
public struct ContainerBackgroundPlacement: Sendable { public static let widget = ContainerBackgroundPlacement() }
public struct WidgetRenderingMode: Equatable, Sendable { public static var fullColor: WidgetRenderingMode { WidgetRenderingMode() }; public static var accented: WidgetRenderingMode { WidgetRenderingMode() }; public static var vibrant: WidgetRenderingMode { WidgetRenderingMode() } }
extension EnvironmentValues { public var widgetFamily: WidgetFamily { get { .systemSmall } set {} }; public var widgetRenderingMode: WidgetRenderingMode { get { .fullColor } set {} }; public var widgetContentMargins: EdgeInsets { EdgeInsets() }; public var showsWidgetContainerBackground: Bool { true } }
public struct AccessoryWidgetBackground: _WPrim { public init() {}; public var body: some View { EmptyView() } }
public protocol _WPrim: View {}
extension Button where Label: View { }

public struct ActivityViewContext<Attributes: ActivityAttributes> { public var attributes: Attributes { fatalError() }; public var state: Attributes.ContentState { fatalError() }; public var isStale: Bool { false }; public var activityID: String { "" } }
@MainActor public struct ActivityConfiguration<Attributes: ActivityAttributes>: WidgetConfiguration { public var body: Never { fatalError() }; public init<Content: View>(for: Attributes.Type, @ViewBuilder content: @escaping (ActivityViewContext<Attributes>) -> Content, dynamicIsland: @escaping (ActivityViewContext<Attributes>) -> DynamicIsland) {} }
@MainActor public struct DynamicIsland { public init<Expanded: View, CL: View, CT: View, M: View>(@DynamicIslandExpandedContentBuilder expanded: @escaping () -> DynamicIslandExpandedContent<Expanded>, @ViewBuilder compactLeading: @escaping () -> CL, @ViewBuilder compactTrailing: @escaping () -> CT, @ViewBuilder minimal: @escaping () -> M) {}; public func keylineTint(_ c: Color?) -> DynamicIsland { self }; public func widgetURL(_ u: URL?) -> DynamicIsland { self } }
public struct DynamicIslandExpandedContent<Content: View> {}
public struct DynamicIslandExpandedRegionPosition: Hashable, Sendable { public static let leading = Self(), trailing = Self(), center = Self(), bottom = Self() }
@MainActor public struct DynamicIslandExpandedRegion<Content: View> { public init(_ p: DynamicIslandExpandedRegionPosition, priority: Double = 0, @ViewBuilder content: @escaping () -> Content) {} }
@resultBuilder public struct DynamicIslandExpandedContentBuilder { public static func buildExpression<C: View>(_ r: DynamicIslandExpandedRegion<C>) -> DynamicIslandExpandedContent<C> { DynamicIslandExpandedContent() }; public static func buildBlock<each C: View>(_ c: repeat DynamicIslandExpandedContent<each C>) -> DynamicIslandExpandedContent<EmptyView> { DynamicIslandExpandedContent() } }
extension View { public nonisolated func activityBackgroundTint(_ c: Color?) -> some View { self }; public nonisolated func activitySystemActionForegroundColor(_ c: Color?) -> some View { self } }
@MainActor public protocol ControlWidgetConfiguration {}
@MainActor public protocol ControlWidget { associatedtype Body: ControlWidgetConfiguration; init(); var body: Body { get } }
@MainActor public protocol ControlWidgetTemplate {}
@resultBuilder public struct ControlWidgetTemplateBuilder { public static func buildBlock<C: ControlWidgetTemplate>(_ c: C) -> C { c } }
@MainActor public struct StaticControlConfiguration<Content: ControlWidgetTemplate>: ControlWidgetConfiguration { public init(kind: String, @ControlWidgetTemplateBuilder content: @escaping () -> Content) {} }
@MainActor public struct ControlWidgetButton<Label: View, Action: AppIntent>: ControlWidgetTemplate { public init(action: Action, @ViewBuilder label: @escaping () -> Label) {} }
extension ControlWidgetConfiguration { public func displayName(_ n: LocalizedStringResource) -> some ControlWidgetConfiguration { self }; public func description(_ d: LocalizedStringResource) -> some ControlWidgetConfiguration { self } }
extension WidgetBundleBuilder { @MainActor public static func buildExpression<C: Widget>(_ c: C) -> C { c }; @MainActor public static func buildExpression<C: ControlWidget>(_ c: C) -> _W { _W() } }
