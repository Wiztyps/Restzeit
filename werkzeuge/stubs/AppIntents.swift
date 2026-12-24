import Foundation
import SwiftUI
public protocol AppIntent: Sendable { associatedtype PerformResult: IntentResult; associatedtype SummaryContent: ParameterSummary = _NoSummary<Self>; static var title: LocalizedStringResource { get }; static var description: IntentDescription? { get }; static var openAppWhenRun: Bool { get }; static var isDiscoverable: Bool { get }; static var parameterSummary: SummaryContent { get }; init(); func perform() async throws -> PerformResult }
extension AppIntent { public static var description: IntentDescription? { nil }; public static var openAppWhenRun: Bool { false }; public static var isDiscoverable: Bool { true } }
public struct _NoSummary<I>: ParameterSummary { public typealias Intent = I }
extension AppIntent where SummaryContent == _NoSummary<Self> { public static var parameterSummary: _NoSummary<Self> { fatalError() } }
public struct IntentDescription: ExpressibleByStringLiteral, Sendable { public init(stringLiteral: String) {}; public init(_ s: LocalizedStringResource, categoryName: LocalizedStringResource? = nil) {} }
public protocol IntentResult {}
public protocol ProvidesDialog {}; public protocol ReturnsValue<Value> { associatedtype Value }; public protocol OpensIntent {}; public protocol ShowsSnippetView {}
public struct _R<V>: IntentResult, ProvidesDialog, ReturnsValue, OpensIntent { public typealias Value = V }
extension IntentResult where Self == _R<Never> { public static func result() -> Self { _R() }; public static func result(dialog: IntentDialog) -> Self { _R() } }
extension IntentResult { public static func result<V>(value: V) -> Self where Self == _R<V> { _R() }; public static func result<V>(value: V, dialog: IntentDialog) -> Self where Self == _R<V> { _R() } }
public struct IntentDialog: ExpressibleByStringInterpolation, Sendable { public init(stringLiteral: String) {}; public init(_ s: LocalizedStringResource) {}; public init(stringInterpolation: DefaultStringInterpolation) {} }
@propertyWrapper public final class IntentParameter<Value>: @unchecked Sendable { public var wrappedValue: Value { get { fatalError() } set {} }; public var projectedValue: IntentParameter<Value> { self }; init(_x: Int) {}
    public func requestValue(_ d: IntentDialog? = nil) async throws -> Value { fatalError() }
    public func needsValueError(_ d: IntentDialog? = nil) -> any Error { fatalError() } }
extension IntentParameter { public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil) { self.init(_x: 0) }; public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default: Value) { self.init(_x: 0) }; public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog) { self.init(_x: 0) }; public convenience init() { self.init(_x: 0) } }
extension IntentParameter where Value == Date { public convenience init(title: LocalizedStringResource, kind: DateKind, requestValueDialog: IntentDialog? = nil) { self.init(_x: 0) }; }
extension IntentParameter where Value == Date? { public convenience init(title: LocalizedStringResource, kind: DateKind, requestValueDialog: IntentDialog? = nil) { self.init(_x: 0) }; }
public enum DateKind: Sendable { case date, dateTime, time }
extension AppIntent { public typealias Parameter = IntentParameter }
public protocol WidgetConfigurationIntent: AppIntent {}
extension WidgetConfigurationIntent { public func perform() async throws -> some IntentResult { _R<Never>() } }
public protocol LiveActivityIntent: AppIntent {}
public protocol SystemIntent: AppIntent {}
public protocol OpenIntent: SystemIntent { associatedtype Value: Sendable; var target: Value { get set } }
public protocol InstanceDisplayRepresentable { var displayRepresentation: DisplayRepresentation { get } }
public protocol SetFocusFilterIntent: AppIntent, InstanceDisplayRepresentable { static var current: Self { get async throws } }
extension SetFocusFilterIntent { public static var current: Self { get async throws { Self() } } }
public struct TypeDisplayRepresentation: ExpressibleByStringLiteral, ExpressibleByStringInterpolation, Sendable { public init(stringLiteral: String) {}; public init(name: LocalizedStringResource) {}; public init(stringInterpolation: DefaultStringInterpolation) {} }
public struct DisplayRepresentation: ExpressibleByStringInterpolation, Sendable { public struct Image: Sendable { public init(systemName: String) {} }; public init(stringLiteral: String) {}; public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: Image? = nil) {}; public init(stringInterpolation: DefaultStringInterpolation) {} }
public protocol AppEntity: Identifiable, Sendable where ID: Sendable { associatedtype DefaultQuery: EntityQuery; static var typeDisplayRepresentation: TypeDisplayRepresentation { get }; var displayRepresentation: DisplayRepresentation { get }; static var defaultQuery: DefaultQuery { get } }
public protocol EntityQuery: Sendable { associatedtype Entity: AppEntity; init(); func entities(for: [Entity.ID]) async throws -> [Entity]; func suggestedEntities() async throws -> [Entity]; func defaultResult() async -> Entity? }
extension EntityQuery { public func suggestedEntities() async throws -> [Entity] { [] }; public func defaultResult() async -> Entity? { nil } }
public protocol EntityStringQuery: EntityQuery { func entities(matching: String) async throws -> [Entity] }
public protocol AppEnum: RawRepresentable, CaseIterable, Hashable, Sendable where RawValue: Sendable { static var typeDisplayRepresentation: TypeDisplayRepresentation { get }; static var caseDisplayRepresentations: [Self: DisplayRepresentation] { get } }
public protocol ParameterSummary { associatedtype Intent }
public struct IntentParameterSummary<Intent: AppIntent>: ParameterSummary {
    public init(_ s: ParameterSummaryString<Intent>, table: String? = nil) {}
    public init(_ s: ParameterSummaryString<Intent>, table: String? = nil, @ParamBuilder<Intent> _ c: () -> [PartialKeyPath<Intent>]) {}
}
@resultBuilder public struct ParamBuilder<Intent> { public static func buildExpression<V>(_ k: KeyPath<Intent, IntentParameter<V>>) -> PartialKeyPath<Intent> { k }; public static func buildBlock(_ k: PartialKeyPath<Intent>...) -> [PartialKeyPath<Intent>] { k } }
extension AppIntent { public typealias Summary = IntentParameterSummary<Self> }
public struct ParameterSummaryString<I>: ExpressibleByStringInterpolation { public init(stringLiteral: String) {}; public struct StringInterpolation: StringInterpolationProtocol { public init(literalCapacity: Int, interpolationCount: Int) {}; public mutating func appendLiteral(_ l: String) {}; public mutating func appendInterpolation<V>(_ k: KeyPath<I, IntentParameter<V>>) {} }; public init(stringInterpolation: StringInterpolation) {} }
public protocol AppShortcutsProvider { @AppShortcutsBuilder static var appShortcuts: [AppShortcut] { get }; static var shortcutTileColor: ShortcutTileColor { get } }
extension AppShortcutsProvider { public static var shortcutTileColor: ShortcutTileColor { .blue }; public static func updateAppShortcutParameters() {} }
public enum ShortcutTileColor: Sendable { case blue, orange, purple, navy, grayBlue, lime, teal, pink, red, yellow, grape, grayBrown, grayGreen, lightBlue, tangerine }
public struct AppShortcut: Sendable { public init<I: AppIntent>(intent: I, phrases: [AppShortcutPhrase<I>], shortTitle: LocalizedStringResource, systemImageName: String) {} }
public struct AppShortcutPhrase<I: AppIntent>: ExpressibleByStringInterpolation { public init(stringLiteral: String) {}; public enum Token { case applicationName }
    public struct StringInterpolation: StringInterpolationProtocol { public init(literalCapacity: Int, interpolationCount: Int) {}; public mutating func appendLiteral(_ l: String) {}; public mutating func appendInterpolation(_ t: Token) {}; public mutating func appendInterpolation<V>(_ k: KeyPath<I, IntentParameter<V>>) {} }
    public init(stringInterpolation: StringInterpolation) {} }
@resultBuilder public struct AppShortcutsBuilder { public static func buildBlock(_ s: AppShortcut...) -> [AppShortcut] { s } }
extension Button { public init<I: AppIntent>(intent: I, @ViewBuilder label: () -> Label) { self.init(action: {}, label: label) } }
extension Toggle { public init<I: AppIntent>(isOn: Bool, intent: I, @ViewBuilder label: () -> Label) { fatalError() } }
public struct AppIntentError: Error {}
