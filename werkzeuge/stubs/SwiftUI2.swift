import Foundation
import UIKit
import UniformTypeIdentifiers
import Combine

extension View {
    // Text und Schrift
    public nonisolated func font(_ f: Font?) -> some View { self }
    public nonisolated func fontWeight(_ w: Font.Weight?) -> some View { self }
    public nonisolated func fontWidth(_ w: Font.Width?) -> some View { self }
    public nonisolated func fontDesign(_ d: Font.Design?) -> some View { self }
    public nonisolated func bold(_ b: Bool = true) -> some View { self }
    public nonisolated func italic(_ b: Bool = true) -> some View { self }
    public nonisolated func monospacedDigit() -> some View { self }
    public nonisolated func strikethrough(_ b: Bool = true, pattern: Int = 0, color: Color? = nil) -> some View { self }
    public nonisolated func underline(_ b: Bool = true, pattern: Int = 0, color: Color? = nil) -> some View { self }
    public nonisolated func kerning(_ k: CGFloat) -> some View { self }
    public nonisolated func tracking(_ k: CGFloat) -> some View { self }
    public nonisolated func lineLimit(_ n: Int?) -> some View { self }
    public nonisolated func lineLimit(_ n: Int, reservesSpace: Bool) -> some View { self }
    public nonisolated func lineLimit(_ n: ClosedRange<Int>) -> some View { self }
    public nonisolated func lineLimit(_ n: PartialRangeFrom<Int>) -> some View { self }
    public nonisolated func lineSpacing(_ n: CGFloat) -> some View { self }
    public nonisolated func minimumScaleFactor(_ n: CGFloat) -> some View { self }
    public nonisolated func allowsTightening(_ b: Bool) -> some View { self }
    public nonisolated func multilineTextAlignment(_ a: TextAlignment) -> some View { self }
    public nonisolated func truncationMode(_ a: Text.TruncationMode) -> some View { self }
    public nonisolated func textCase(_ c: Text.Case?) -> some View { self }
    public nonisolated func textSelection<S: TextSelectability>(_ s: S) -> some View { self }
    public nonisolated func dynamicTypeSize(_ s: DynamicTypeSize) -> some View { self }
    public nonisolated func dynamicTypeSize(_ s: PartialRangeThrough<DynamicTypeSize>) -> some View { self }
    // Farben, Hintergrund
    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some View { self }
    public nonisolated func foregroundStyle<S: ShapeStyle, T: ShapeStyle>(_ s: S, _ t: T) -> some View { self }
    public nonisolated func foregroundColor(_ c: Color?) -> some View { self }
    public nonisolated func tint(_ c: Color?) -> some View { self }
    public nonisolated func tint<S: ShapeStyle>(_ c: S?) -> some View { self }
    public nonisolated func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public nonisolated func background<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public nonisolated func background<S: ShapeStyle, T: Shape>(_ s: S, in: T, fillStyle: FillStyle = FillStyle()) -> some View { self }
    public nonisolated func background<S: ShapeStyle, T: InsettableShape>(_ s: S, in: T, fillStyle: FillStyle = FillStyle()) -> some View { self }
    @_disfavoredOverload public nonisolated func background<V: View>(_ v: V, alignment: Alignment = .center) -> some View { self }
    public nonisolated func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    @_disfavoredOverload public nonisolated func overlay<V: View>(_ v: V, alignment: Alignment = .center) -> some View { self }
    public nonisolated func overlay<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public nonisolated func border<S: ShapeStyle>(_ s: S, width: CGFloat = 1) -> some View { self }
    public nonisolated func shadow(color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public nonisolated func opacity(_ o: Double) -> some View { self }
    public nonisolated func blendMode(_ b: BlendMode) -> some View { self }
    public nonisolated func compositingGroup() -> some View { self }
    public nonisolated func drawingGroup(opaque: Bool = false) -> some View { self }
    public nonisolated func mask<M: View>(alignment: Alignment = .center, @ViewBuilder _ m: () -> M) -> some View { self }
    public nonisolated func clipShape<S: Shape>(_ s: S, style: FillStyle = FillStyle()) -> some View { self }
    public nonisolated func clipped(antialiased: Bool = false) -> some View { self }
    public nonisolated func blur(radius: CGFloat, opaque: Bool = false) -> some View { self }
    public nonisolated func grayscale(_ v: Double) -> some View { self }
    public nonisolated func saturation(_ v: Double) -> some View { self }
    public nonisolated func preferredColorScheme(_ c: ColorScheme?) -> some View { self }
    public nonisolated func symbolRenderingMode(_ m: SymbolRenderingMode?) -> some View { self }
    public nonisolated func symbolVariant(_ m: SymbolVariants) -> some View { self }
    public nonisolated func symbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ t: T, isActive: Bool = true) -> some View { self }
    public nonisolated func symbolEffect<T: DiscreteSymbolEffect & SymbolEffect, U: Equatable>(_ t: T, value: U) -> some View { self }
    public nonisolated func imageScale(_ s: Image.Scale) -> some View { self }
    public nonisolated func redacted(reason: RedactionReasons) -> some View { self }
    public nonisolated func unredacted() -> some View { self }
    public nonisolated func privacySensitive(_ b: Bool = true) -> some View { self }
    // Größe und Lage
    public nonisolated func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public nonisolated func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public nonisolated func containerRelativeFrame(_ a: Axis.Set, alignment: Alignment = .center) -> some View { self }
    public nonisolated func padding(_ e: Edge.Set = .all, _ l: CGFloat? = nil) -> some View { self }
    public nonisolated func padding(_ l: CGFloat) -> some View { self }
    public nonisolated func padding(_ i: EdgeInsets) -> some View { self }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public nonisolated func offset(_ s: CGSize) -> some View { self }
    public nonisolated func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public nonisolated func position(_ p: CGPoint) -> some View { self }
    public nonisolated func fixedSize() -> some View { self }
    public nonisolated func fixedSize(horizontal: Bool, vertical: Bool) -> some View { self }
    public nonisolated func layoutPriority(_ v: Double) -> some View { self }
    public nonisolated func aspectRatio(_ r: CGFloat? = nil, contentMode: ContentMode) -> some View { self }
    public nonisolated func scaledToFit() -> some View { self }
    public nonisolated func scaledToFill() -> some View { self }
    public nonisolated func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some View { self }
    public nonisolated func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View { self }
    public nonisolated func rotationEffect(_ a: Angle, anchor: UnitPoint = .center) -> some View { self }
    public nonisolated func rotation3DEffect(_ a: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some View { self }
    public nonisolated func zIndex(_ v: Double) -> some View { self }
    public nonisolated func alignmentGuide(_ g: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { self }
    public nonisolated func alignmentGuide(_ g: VerticalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { self }
    public nonisolated func ignoresSafeArea(_ r: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { self }
    public nonisolated func safeAreaInset<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { self }
    public nonisolated func safeAreaPadding(_ e: Edge.Set = .all, _ l: CGFloat? = nil) -> some View { self }
    public nonisolated func contentMargins(_ e: Edge.Set = .all, _ l: CGFloat?, for: ContentMarginPlacement = .automatic) -> some View { self }
    public nonisolated func gridCellColumns(_ n: Int) -> some View { self }
    public nonisolated func gridColumnAlignment(_ a: HorizontalAlignment) -> some View { self }
    // Listen
    public nonisolated func listStyle<S: ListStyle>(_ s: S) -> some View { self }
    public nonisolated func listRowInsets(_ i: EdgeInsets?) -> some View { self }
    public nonisolated func listRowBackground<V: View>(_ v: V?) -> some View { self }
    public nonisolated func listRowSeparator(_ v: Visibility, edges: VerticalEdge.Set = .all) -> some View { self }
    public nonisolated func listRowSeparatorTint(_ c: Color?, edges: VerticalEdge.Set = .all) -> some View { self }
    public nonisolated func listSectionSeparator(_ v: Visibility, edges: VerticalEdge.Set = .all) -> some View { self }
    public nonisolated func listSectionSpacing(_ s: CGFloat) -> some View { self }
    public nonisolated func listSectionSpacing(_ s: ListSectionSpacing) -> some View { self }
    public nonisolated func listRowSpacing(_ s: CGFloat?) -> some View { self }
    public nonisolated func headerProminence(_ p: Prominence) -> some View { self }
    public nonisolated func scrollContentBackground(_ v: Visibility) -> some View { self }
    public nonisolated func scrollIndicators(_ v: ScrollIndicatorVisibility, axes: Axis.Set = [.vertical, .horizontal]) -> some View { self }
    public nonisolated func scrollDismissesKeyboard(_ m: ScrollDismissesKeyboardMode) -> some View { self }
    public nonisolated func scrollBounceBehavior(_ m: ScrollBounceBehavior, axes: Axis.Set = [.vertical]) -> some View { self }
    public nonisolated func scrollDisabled(_ d: Bool) -> some View { self }
    public nonisolated func swipeActions<T: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> some View { self }
    public nonisolated func deleteDisabled(_ b: Bool) -> some View { self }
    public nonisolated func moveDisabled(_ b: Bool) -> some View { self }
    public nonisolated func refreshable(action: @escaping @Sendable () async -> Void) -> some View { self }
    public nonisolated func contextMenu<M: View>(@ViewBuilder menuItems: () -> M) -> some View { self }
    public nonisolated func formStyle(_ s: Int) -> some View { self }
    // Navigation
    public nonisolated func navigationTitle(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func navigationTitle<S: StringProtocol>(_ t: S) -> some View { self }
    public nonisolated func navigationBarTitleDisplayMode(_ m: NavigationBarItem.TitleDisplayMode) -> some View { self }
    public nonisolated func navigationBarBackButtonHidden(_ b: Bool = true) -> some View { self }
    public nonisolated func navigationDestination<D: Hashable, C: View>(for: D.Type, @ViewBuilder destination: @escaping (D) -> C) -> some View { self }
    public nonisolated func navigationDestination<D: Hashable, C: View>(item: Binding<D?>, @ViewBuilder destination: @escaping (D) -> C) -> some View { self }
    public nonisolated func navigationDestination<V: View>(isPresented: Binding<Bool>, @ViewBuilder destination: () -> V) -> some View { self }
    public nonisolated func toolbar<C: ToolbarContent>(@ToolbarContentBuilder content: () -> C) -> some View { self }
    public nonisolated func toolbar<C: View>(@ViewBuilder content: () -> C) -> some View { self }
    public nonisolated func toolbar(_ v: Visibility, for: ToolbarPlacement...) -> some View { self }
    public nonisolated func toolbarBackground<S: ShapeStyle>(_ s: S, for: ToolbarPlacement...) -> some View { self }
    public nonisolated func toolbarBackground(_ v: Visibility, for: ToolbarPlacement...) -> some View { self }
    public nonisolated func toolbarBackgroundVisibility(_ v: Visibility, for: ToolbarPlacement...) -> some View { self }
    public nonisolated func toolbarColorScheme(_ c: ColorScheme?, for: ToolbarPlacement...) -> some View { self }
    public nonisolated func tabItem<V: View>(@ViewBuilder _ l: () -> V) -> some View { self }
    public nonisolated func badge(_ n: Int) -> some View { self }
    public nonisolated func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { self }
    public nonisolated func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View { self }
    // Blätter und Hinweise
    public nonisolated func sheet<C: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> C) -> some View { self }
    public nonisolated func sheet<I: Identifiable, C: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> C) -> some View { self }
    public nonisolated func fullScreenCover<C: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> C) -> some View { self }
    public nonisolated func fullScreenCover<I: Identifiable, C: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> C) -> some View { self }
    public nonisolated func popover<C: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> C) -> some View { self }
    public nonisolated func presentationDetents(_ d: Set<PresentationDetent>) -> some View { self }
    public nonisolated func presentationDetents(_ d: Set<PresentationDetent>, selection: Binding<PresentationDetent>) -> some View { self }
    public nonisolated func presentationDragIndicator(_ v: Visibility) -> some View { self }
    public nonisolated func presentationBackground<S: ShapeStyle>(_ s: S) -> some View { self }
    public nonisolated func presentationCornerRadius(_ r: CGFloat?) -> some View { self }
    public nonisolated func interactiveDismissDisabled(_ b: Bool = true) -> some View { self }
    public nonisolated func alert<A: View, M: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    @_disfavoredOverload public nonisolated func alert<S: StringProtocol, A: View, M: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public nonisolated func alert<A: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { self }
    @_disfavoredOverload public nonisolated func alert<S: StringProtocol, A: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { self }
    public nonisolated func alert<A: View, M: View, T>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    @_disfavoredOverload public nonisolated func alert<S: StringProtocol, A: View, M: View, T>(_ k: S, isPresented: Binding<Bool>, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    public nonisolated func confirmationDialog<A: View, M: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    @_disfavoredOverload public nonisolated func confirmationDialog<S: StringProtocol, A: View, M: View>(_ k: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public nonisolated func confirmationDialog<A: View>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { self }
    @_disfavoredOverload public nonisolated func confirmationDialog<S: StringProtocol, A: View>(_ k: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { self }
    public nonisolated func confirmationDialog<A: View, M: View, T>(_ k: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    @_disfavoredOverload public nonisolated func confirmationDialog<S: StringProtocol, A: View, M: View, T>(_ k: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    public nonisolated func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { self }
    public nonisolated func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View { self }
    public nonisolated func fileExporter<D: FileDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View { self }
    // Bedienung
    public nonisolated func buttonStyle<S: ButtonStyle>(_ s: S) -> some View { self }
    public nonisolated func buttonStyle<S: PrimitiveButtonStyle>(_ s: S) -> some View { self }
    public nonisolated func toggleStyle<S: ToggleStyle>(_ s: S) -> some View { self }
    public nonisolated func pickerStyle<S: PickerStyle>(_ s: S) -> some View { self }
    public nonisolated func datePickerStyle<S: DatePickerStyle>(_ s: S) -> some View { self }
    public nonisolated func labelStyle<S: LabelStyle>(_ s: S) -> some View { self }
    public nonisolated func textFieldStyle<S: TextFieldStyle>(_ s: S) -> some View { self }
    public nonisolated func progressViewStyle<S: ProgressViewStyle>(_ s: S) -> some View { self }
    public nonisolated func gaugeStyle<S: GaugeStyle>(_ s: S) -> some View { self }
    public nonisolated func tabViewStyle<S: TabViewStyle>(_ s: S) -> some View { self }
    public nonisolated func indexViewStyle<S: IndexViewStyle>(_ s: S) -> some View { self }
    public nonisolated func labelsHidden() -> some View { self }
    public nonisolated func controlSize(_ s: ControlSize) -> some View { self }
    public nonisolated func disabled(_ b: Bool) -> some View { self }
    public nonisolated func hidden() -> some View { self }
    public nonisolated func allowsHitTesting(_ b: Bool) -> some View { self }
    public nonisolated func contentShape<S: Shape>(_ s: S, eoFill: Bool = false) -> some View { self }
    public nonisolated func contentShape<S: Shape>(_ k: ContentShapeKinds, _ s: S, eoFill: Bool = false) -> some View { self }
    public nonisolated func onTapGesture(count: Int = 1, perform: @escaping @MainActor () -> Void) -> some View { self }
    public nonisolated func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol, perform: @escaping @MainActor (CGPoint) -> Void) -> some View { self }
    public nonisolated func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, perform: @escaping @MainActor () -> Void, onPressingChanged: ((Bool) -> Void)? = nil) -> some View { self }
    public nonisolated func gesture<G: Gesture>(_ g: G) -> some View { self }
    public nonisolated func simultaneousGesture<G: Gesture>(_ g: G) -> some View { self }
    public nonisolated func highPriorityGesture<G: Gesture>(_ g: G) -> some View { self }
    public nonisolated func focused(_ c: FocusState<Bool>.Binding) -> some View { self }
    public nonisolated func focused<V: Hashable>(_ c: FocusState<V>.Binding, equals: V) -> some View { self }
    public nonisolated func submitLabel(_ l: SubmitLabel) -> some View { self }
    public nonisolated func onSubmit(of: SubmitTriggers = .text, _ a: @escaping @MainActor () -> Void) -> some View { self }
    public nonisolated func keyboardType(_ t: UIKeyboardType) -> some View { self }
    public nonisolated func textContentType(_ t: UITextContentType?) -> some View { self }
    public nonisolated func textInputAutocapitalization(_ a: TextInputAutocapitalization?) -> some View { self }
    public nonisolated func autocorrectionDisabled(_ b: Bool = true) -> some View { self }
    public nonisolated func draggable<T: Transferable>(_ p: @autoclosure @escaping () -> T) -> some View { self }
    public nonisolated func dropDestination<T: Transferable>(for: T.Type, action: @escaping ([T], CGPoint) -> Bool, isTargeted: @escaping (Bool) -> Void = { _ in }) -> some View { self }
    // Lebenszyklus
    public nonisolated func onAppear(perform: (@MainActor () -> Void)? = nil) -> some View { self }
    public nonisolated func onDisappear(perform: (@MainActor () -> Void)? = nil) -> some View { self }
    public nonisolated func task(priority: TaskPriority = .userInitiated, _ a: @escaping @Sendable @MainActor () async -> Void) -> some View { self }
    public nonisolated func task<T: Equatable>(id: T, priority: TaskPriority = .userInitiated, _ a: @escaping @Sendable @MainActor () async -> Void) -> some View { self }
    public nonisolated func onChange<V: Equatable>(of: V, initial: Bool = false, _ a: @escaping @MainActor (V, V) -> Void) -> some View { self }
    public nonisolated func onChange<V: Equatable>(of: V, initial: Bool = false, _ a: @escaping @MainActor () -> Void) -> some View { self }
    public nonisolated func onReceive(_ p: NotificationCenter.Publisher, perform: @escaping @MainActor (Notification) -> Void) -> some View { self }
    public nonisolated func onOpenURL(perform: @escaping @MainActor (URL) -> Void) -> some View { self }
    public nonisolated func id<ID: Hashable>(_ i: ID) -> some View { self }
    public nonisolated func tag<V: Hashable>(_ t: V) -> some View { self }
    public nonisolated func equatable() -> some View { self }
    public nonisolated func environment<V>(_ k: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> some View { self }
    public nonisolated func environment<T: AnyObject & Observable>(_ o: T?) -> some View { self }
    public nonisolated func transformEnvironment<V>(_ k: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void) -> some View { self }
    public nonisolated func preference<K: PreferenceKey>(key: K.Type = K.self, value: K.Value) -> some View { self }
    public nonisolated func onPreferenceChange<K: PreferenceKey>(_ k: K.Type = K.self, perform: @escaping (K.Value) -> Void) -> some View where K.Value: Equatable { self }
    public nonisolated func onGeometryChange<T: Equatable>(for: T.Type, of: @escaping (GeometryProxy) -> T, action: @escaping (T) -> Void) -> some View { self }
    // Bewegung
    public nonisolated func animation<V: Equatable>(_ a: Animation?, value: V) -> some View { self }
    public nonisolated func transition(_ t: AnyTransition) -> some View { self }
    public nonisolated func contentTransition(_ t: ContentTransition) -> some View { self }
    public nonisolated func matchedGeometryEffect<ID: Hashable>(id: ID, in: Namespace.ID) -> some View { self }
    public nonisolated func sensoryFeedback<T: Equatable>(_ f: SensoryFeedback, trigger: T) -> some View { self }
    public nonisolated func sensoryFeedback<T: Equatable>(_ f: SensoryFeedback, trigger: T, condition: @escaping (T, T) -> Bool) -> some View { self }
    public nonisolated func sensoryFeedback<T: Equatable>(trigger: T, _ f: @escaping (T, T) -> SensoryFeedback?) -> some View { self }
    public nonisolated func modifier<M: ViewModifier>(_ m: M) -> ModifiedContent<Self, M> { ModifiedContent() }
    // Barrierefreiheit
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ t: S) -> some View { self }
    public nonisolated func accessibilityLabel(_ t: Text) -> some View { self }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ t: S) -> some View { self }
    public nonisolated func accessibilityHint(_ k: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityHint<S: StringProtocol>(_ t: S) -> some View { self }
    public nonisolated func accessibilityHidden(_ b: Bool) -> some View { self }
    public nonisolated func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { self }
    public nonisolated func accessibilityAddTraits(_ t: AccessibilityTraits) -> some View { self }
    public nonisolated func accessibilityRemoveTraits(_ t: AccessibilityTraits) -> some View { self }
    public nonisolated func accessibilityIdentifier(_ t: String) -> some View { self }
    public nonisolated func accessibilitySortPriority(_ t: Double) -> some View { self }
    public nonisolated func accessibilityAction(_ k: AccessibilityActionKind = .default, _ h: @escaping () -> Void) -> some View { self }
    public nonisolated func accessibilityAction(named: LocalizedStringKey, _ h: @escaping () -> Void) -> some View { self }
    @_disfavoredOverload public nonisolated func accessibilityAction<S: StringProtocol>(named: S, _ h: @escaping () -> Void) -> some View { self }
    public nonisolated func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View { self }
    public nonisolated func accessibilityShowsLargeContentViewer() -> some View { self }
}
public struct ViewDimensions { public var width: CGFloat { 0 }; public var height: CGFloat { 0 }; public subscript(_ g: HorizontalAlignment) -> CGFloat { 0 }; public subscript(_ g: VerticalAlignment) -> CGFloat { 0 } }
public struct ContentMarginPlacement: Sendable { public static var automatic: ContentMarginPlacement { ContentMarginPlacement() }; public static var scrollContent: ContentMarginPlacement { ContentMarginPlacement() } }
public struct SymbolVariants: Hashable, Sendable { public static let fill = SymbolVariants(), none = SymbolVariants(), circle = SymbolVariants() }
public protocol TextSelectability {}; public struct EnabledTextSelectability: TextSelectability {}; extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: EnabledTextSelectability { EnabledTextSelectability() } }
public enum Prominence: Sendable { case standard, increased }
public struct ListSectionSpacing: Sendable { public static let `default` = ListSectionSpacing(), compact = ListSectionSpacing() }
public struct ScrollIndicatorVisibility: Equatable { public static var hidden: ScrollIndicatorVisibility { ScrollIndicatorVisibility() }; public static var automatic: ScrollIndicatorVisibility { ScrollIndicatorVisibility() }; public static var never: ScrollIndicatorVisibility { ScrollIndicatorVisibility() } }
public struct ScrollBounceBehavior: Sendable { public static var basedOnSize: ScrollBounceBehavior { ScrollBounceBehavior() }; public static var always: ScrollBounceBehavior { ScrollBounceBehavior() } }
extension Image { public nonisolated func accessibilityHidden(_ b: Bool) -> some View { self } }
#if canImport(SwiftUI)
#endif
extension View { public nonisolated func previewDisplayName(_ s: String?) -> some View { self } }

extension MutableCollection { public mutating func move(fromOffsets: IndexSet, toOffset: Int) {} }
extension RangeReplaceableCollection where Self: MutableCollection { public mutating func remove(atOffsets: IndexSet) {} }
extension UIColor { public convenience init(_ c: Color) { self.init(white: 0, alpha: 1) } }

public struct ProjectionTransform { public init(_ m: CGAffineTransform) {}; public init() {} }
public protocol Animatable { associatedtype AnimatableData; var animatableData: AnimatableData { get set } }
public protocol GeometryEffect: Animatable, ViewModifier { func effectValue(size: CGSize) -> ProjectionTransform }
extension GeometryEffect { @MainActor public func body(content: Content) -> some View { content } }

extension View { public nonisolated func onContinueUserActivity(_ activityType: String, perform action: @escaping @MainActor (NSUserActivity) -> Void) -> some View { self } }
