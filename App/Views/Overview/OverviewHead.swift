import RestzeitCore
import SwiftUI

/// Kopf der Übersicht: der Umschalter, darunter Kennzahlen („Alles“) oder Kacheln („Listen“).
///
/// Beide liegen übereinander und füllen dieselbe Höhe, zu sehen ist immer nur eines. So bleibt beim Wechsel alles
/// darunter an seinem Platz, auch mit großer Schrift. Gehört als `header` über einen leeren Abschnitt (siehe `bareHeader`).
struct OverviewHead: View {
    let entries: [OverviewEntry]
    let now: Date
    @Binding var mode: OverviewMode

    var body: some View {
        let counts = OverviewPlanner.counts(entries, now: now, calendar: AppFormat.calendar)
        VStack(spacing: 12) {
            SegmentBar(OverviewMode.allCases.map { ($0, $0.title) }, selection: $mode)
            ZStack {
                SummaryBar(counts: counts)
                    .shown(mode == .all)
                ListTiles(counts: counts)
                    .shown(mode == .lists)
            }
            .fixedSize(horizontal: false, vertical: true)
            .animation(.easeOut(duration: 0.18), value: mode)
        }
        .bareHeader(top: 2)
    }
}

private extension View {
    /// Blendet aus, ohne den Platz freizugeben.
    func shown(_ isShown: Bool) -> some View {
        opacity(isShown ? 1 : 0)
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
    }
}

/// „Alles“: was drängt, als ruhiger Block in der Themenfarbe.
private struct SummaryBar: View {
    @Environment(\.theme) private var theme
    let counts: OverviewCounts

    var body: some View {
        HStack(spacing: 0) {
            cell(.overdue, L("Überfällig", "Overdue"), counts.overdue, tint: counts.overdue > 0 ? theme.signal : theme.onMain)
            divider
            cell(.today, L("Heute", "Today"), counts.today)
            divider
            cell(.week, L("In 7 Tagen", "Next 7 days"), counts.week)
        }
        .background(theme.main, in: RoundedRectangle(cornerRadius: theme.listRadius, style: .continuous))
    }

    private var divider: some View {
        Rectangle().fill(theme.main2).frame(width: 1, height: 58)
    }

    private func cell(_ scope: ListScope, _ title: String, _ value: Int, tint: Color? = nil) -> some View {
        HeadField(scope: scope, title: title, value: value) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(value)")
                    .font(.title.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(tint ?? theme.onMain)
                    .contentTransition(.numericText())
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.onMain.opacity(0.88))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
    }
}

/// „Listen“: vier Kacheln wie in der Erinnerungen-App. Zusammen haben sie den Umriss der Kennzahlen, als wäre deren
/// Block in vier Stücke geteilt. So bleibt die Form beim Wechsel stehen.
private struct ListTiles: View {
    private static let gap: CGFloat = 6

    @Environment(\.theme) private var theme
    let counts: OverviewCounts

    var body: some View {
        VStack(spacing: Self.gap) {
            HStack(spacing: Self.gap) {
                tile(.today, counts.today, symbol: "sun.max", corner: \.topLeading, isMain: true)
                tile(.overdue, counts.overdue, symbol: "exclamationmark.circle", corner: \.topTrailing, symbolTint: counts.overdue > 0 ? theme.over : nil)
            }
            HStack(spacing: Self.gap) {
                tile(.unscheduled, counts.unscheduled, symbol: "tray", corner: \.bottomLeading)
                tile(.all, counts.active, symbol: "list.bullet", corner: \.bottomTrailing)
            }
        }
    }

    private func tile(
        _ scope: ListScope, _ value: Int, symbol: String, corner: WritableKeyPath<RectangleCornerRadii, CGFloat>,
        isMain: Bool = false, symbolTint: Color? = nil
    ) -> some View {
        HeadField(scope: scope, title: scope.title, value: value) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(symbolTint ?? (isMain ? theme.signal : theme.accent))
                    .frame(width: 22)
                Text(scope.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isMain ? theme.onMain : theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(value)")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(isMain ? theme.onMain : theme.ink)
                    .contentTransition(.numericText())
                    .layoutPriority(1)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .frame(minHeight: 45)
        }
        .background(isMain ? theme.main : theme.card, in: shape(corner))
    }

    private func shape(_ corner: WritableKeyPath<RectangleCornerRadii, CGFloat>) -> UnevenRoundedRectangle {
        var radii = RectangleCornerRadii(topLeading: 10, bottomLeading: 10, bottomTrailing: 10, topTrailing: 10)
        radii[keyPath: corner] = theme.listRadius
        return UnevenRoundedRectangle(cornerRadii: radii, style: .continuous)
    }
}

/// Feld im Kopf der Übersicht. Antippen zeigt die Einträge dahinter.
private struct HeadField<Content: View>: View {
    @Environment(AppRouter.self) private var router
    let scope: ListScope
    let title: String
    let value: Int
    @ViewBuilder let content: Content

    var body: some View {
        // Schaltfläche statt NavigationLink: Der Weg führt über den Router, wie bei Widgets und Mitteilungen.
        Button {
            router.overviewPath.append(.list(scope))
        } label: {
            content
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(AppText.entries(value))")
    }
}
