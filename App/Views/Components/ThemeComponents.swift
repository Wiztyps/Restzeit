import RestzeitCore
import SwiftUI

// Bausteine, die überall gleich aussehen. Farben und Rundungen kommen aus `AppTheme`.

/// Hintergrund und Zeilenfarbe für Listen und Formulare.
private struct ThemedListModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(theme.page.ignoresSafeArea())
            .foregroundStyle(theme.ink)
    }
}

private struct ThemedRowsModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .listRowBackground(theme.card)
            .listRowSeparatorTint(theme.line)
    }
}

/// Nach unten ziehen gleicht sofort ab. Ohne verbundenen Kalender gibt es nichts zu holen.
private struct PullToSyncModifier: ViewModifier {
    @Environment(MirrorService.self) private var mirror

    func body(content: Content) -> some View {
        if mirror.isConfigured {
            content.refreshable { await DataCoordinator.shared.refreshNow() }
        } else {
            content
        }
    }
}

extension View {
    func pullToSync() -> some View { modifier(PullToSyncModifier()) }

    /// Auf eine `List` oder `Form`.
    func themedList() -> some View { modifier(ThemedListModifier()) }

    /// Auf Abschnitte oder eine Gruppe von Abschnitten.
    func themedRows() -> some View { modifier(ThemedRowsModifier()) }

    /// Eigene Rahmen (Umschalter, Knöpfe) über einem Abschnitt, als dessen `header`.
    ///
    /// Nie als Zeile: iOS rundet die erste und die letzte Zeile eines Abschnitts ab, seit iOS 26 mit rund 26 Punkten,
    /// und schneidet ihren Inhalt darauf zu. Was eine eigene Rundung hat, sieht dann an den Ecken verzogen aus.
    func bareHeader(top: CGFloat = 0, bottom: CGFloat = 0) -> some View {
        frame(maxWidth: .infinity)
            .textCase(nil)
            .listRowInsets(EdgeInsets(top: top, leading: 0, bottom: bottom, trailing: 0))
    }

    /// Karte in der Themenfarbe als gewöhnliche Zeile. Ihre Ecken zeichnet iOS, so passen sie zu den Karten darunter.
    func mainRow(_ theme: AppTheme, insets: EdgeInsets) -> some View {
        listRowInsets(insets)
            .listRowBackground(theme.main)
            .listRowSeparator(.hidden)
    }

    /// Raster der Zeilen in „Alles“ und „Listen“: das Symbol 24 Punkte breit, Titel und Werte auf denselben Kanten.
    /// Beide Ansichten benutzen es, damit beim Wechsel nichts springt.
    func gridRow() -> some View {
        padding(.vertical, 5)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
            .alignmentGuide(.listRowSeparatorLeading) { _ in 36 }
    }

    /// Zeile ohne Karte, nur für Inhalt ohne eigenen Rahmen (siehe `bareHeader`).
    func bareRow(top: CGFloat = 0, bottom: CGFloat = 0) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 0, bottom: bottom, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

/// Überschrift eines Abschnitts mit Anzahl.
struct SectionTitle: View {
    @Environment(\.theme) private var theme
    let title: String
    var detail: String?
    var tint: Color?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint ?? theme.ink2)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
            }
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Umschalter mit wenigen Feldern.
struct SegmentBar<Value: Hashable>: View {
    struct Option: Identifiable {
        let value: Value
        let title: String
        var id: Value { value }
    }

    @Environment(\.theme) private var theme
    let options: [Option]
    @Binding var selection: Value
    /// Wo die Markierung steht. Eigener Zustand, damit sie auch dann gleitet, wenn der Inhalt darunter ohne Animation wechselt.
    @State private var marked: Value

    private static var spacing: CGFloat { 2 }

    init(_ options: [(Value, String)], selection: Binding<Value>) {
        self.options = options.map { Option(value: $0.0, title: $0.1) }
        _selection = selection
        _marked = State(initialValue: selection.wrappedValue)
    }

    var body: some View {
        HStack(spacing: Self.spacing) {
            ForEach(options) { option in
                segment(option)
            }
        }
        .background(alignment: .leading) { marker }
        .padding(3)
        .background(theme.fill, in: RoundedRectangle(cornerRadius: theme.controlRadius, style: .continuous))
        // Bewegt nur den Umschalter, nicht den Inhalt darunter.
        .animation(SlideMotion.animation, value: marked)
        .onChange(of: selection) { _, new in
            // In einer eigenen Transaktion: Beim Wechsel des Inhalts sind Animationen aus, die Markierung soll trotzdem gleiten.
            withTransaction(Transaction()) { marked = new }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    /// Ein einziges Feld, das von Platz zu Platz gleitet. Zwei, die einander ablösen, wären unterwegs durchscheinend.
    private var marker: some View {
        GeometryReader { proxy in
            if let index = options.firstIndex(where: { $0.value == marked }) {
                let width = max(0, (proxy.size.width - CGFloat(options.count - 1) * Self.spacing) / CGFloat(options.count))
                RoundedRectangle(cornerRadius: max(2, theme.controlRadius - 3), style: .continuous)
                    .fill(theme.raised)
                    .shadow(color: .black.opacity(0.10), radius: 1, y: 1)
                    .frame(width: width)
                    .offset(x: CGFloat(index) * (width + Self.spacing))
            }
        }
    }

    private func segment(_ option: Option) -> some View {
        let isSelected = marked == option.value
        return Button {
            selection = option.value
        } label: {
            Text(option.title)
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? theme.ink : theme.ink2)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == option.value ? .isSelected : [])
    }
}

/// Farbiges Symbol in einem abgerundeten Quadrat (Ereignisse, Listen).
struct ItemIcon: View {
    @Environment(\.theme) private var theme
    let symbol: String
    let colorHex: String
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(theme.card)
            .frame(width: size, height: size)
            .background(Color.list(colorHex), in: shape)
            .accessibilityHidden(true)
    }

    private var shape: AnyShape {
        theme.layout == .playful ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

/// Auffällige Schaltfläche über die volle Breite.
struct MainButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(theme.onAccent)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(theme.accent, in: RoundedRectangle(cornerRadius: theme.controlRadius + 2, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

/// Kleine Angabe mit Symbol, z. B. ein erkanntes Datum.
struct DetailChip: View {
    @Environment(\.theme) private var theme
    let text: String
    let systemImage: String
    var tint: Color?

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
            Text(text)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        }
        .foregroundStyle(tint ?? theme.ink)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(theme.fill, in: RoundedRectangle(cornerRadius: theme.controlRadius, style: .continuous))
    }
}

/// Ordnet Ansichten fortlaufend an und bricht um, wenn die Zeile voll ist.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(width: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                anchor: .topLeading, proposal: .unspecified
            )
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return (origins, CGSize(width: widest, height: y + rowHeight))
    }
}

/// Hinweis, wenn es nichts zu zeigen gibt.
struct EmptyHint: View {
    @Environment(\.theme) private var theme
    let title: String
    let systemImage: String
    var message: String?

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.title)
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(theme.ink)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(theme.ink2)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }
}

/// Rückmeldung am unteren Bildschirmrand.
struct ToastOverlay: View {
    @Environment(ToastCenter.self) private var toasts
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            if let toast = toasts.current {
                HStack(spacing: 12) {
                    Image(systemName: toast.systemImage)
                        .foregroundStyle(theme.accent)
                    Text(toast.message)
                        .font(.subheadline)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let actionTitle = toast.actionTitle {
                        Button(actionTitle) {
                            toasts.performAction()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.accent)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
                        .strokeBorder(theme.line, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.14), radius: 14, y: 5)
                .padding(.horizontal, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(toast.id)
                .onTapGesture { toasts.dismiss() }
            }
        }
        .animation(.spring(duration: 0.35), value: toasts.current?.id)
    }
}

/// Heutiges Datum über dem großen Titel.
struct TodayLabel: View {
    @Environment(\.theme) private var theme
    /// „Mi., 23. Dez.“ statt „Mittwoch, 23. Dezember“, wo rechts daneben viel steht.
    var isShort = false

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            Text(isShort ? AppFormat.dates.short(timeline.date) : AppFormat.fullDay(timeline.date))
                .font(.footnote.weight(.medium))
                .foregroundStyle(theme.ink2)
                .lineLimit(1)
                .fixedSize()
                .barTextSize()
        }
    }
}

extension View {
    /// In der Titelleiste ist der Platz fest. Schrift wächst dort nur bis hierhin mit, sonst schiebt sie die Knöpfe hinaus.
    func barTextSize() -> some View { dynamicTypeSize(...DynamicTypeSize.xLarge) }
}

extension ToolbarContent {
    /// iOS 26 legt hinter alles in der Titelleiste eine Glasfläche. Reiner Text und eigene Kapseln stehen besser ohne sie.
    @ToolbarContentBuilder
    func withoutGlass() -> some ToolbarContent {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
        #else
        self
        #endif
    }
}
