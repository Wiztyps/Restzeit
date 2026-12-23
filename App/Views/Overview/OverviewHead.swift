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
        Rectangle().fill(theme.main2).frame(width: 1, height: 44)
    }

    private func cell(_ scope: ListScope, _ title: String, _ value: Int, tint: Color? = nil) -> some View {
        HeadField(scope: scope, title: title, value: value, tint: tint ?? theme.onMain, titleTint: theme.onMain.opacity(0.88))
    }
}

/// „Listen“: Kacheln für alles, was quer durch die Listen geht. Dieselben drei Spalten wie die Kennzahlen.
private struct ListTiles: View {
    @Environment(\.theme) private var theme
    let counts: OverviewCounts

    var body: some View {
        HStack(spacing: 9) {
            tile(.today, counts.today, symbol: "sun.max", isMain: true)
            tile(.unscheduled, counts.unscheduled, symbol: "tray")
            tile(.all, counts.active, symbol: "list.bullet")
        }
    }

    private func tile(_ scope: ListScope, _ value: Int, symbol: String, isMain: Bool = false) -> some View {
        HeadField(
            scope: scope, title: scope.title, value: value,
            tint: isMain ? theme.onMain : theme.ink, titleTint: isMain ? theme.onMain.opacity(0.88) : theme.ink2,
            symbol: symbol, symbolTint: isMain ? theme.signal : theme.accent, inset: 14
        )
        .background(isMain ? theme.main : theme.card, in: RoundedRectangle(cornerRadius: theme.listRadius, style: .continuous))
    }
}

/// Zahl mit Beschriftung, in Kennzahlen und Kacheln gleich gesetzt. Antippen zeigt die Einträge dahinter.
private struct HeadField: View {
    @Environment(AppRouter.self) private var router
    let scope: ListScope
    let title: String
    let value: Int
    let tint: Color
    let titleTint: Color
    var symbol: String?
    var symbolTint: Color = .primary
    var inset: CGFloat = 16

    var body: some View {
        // Schaltfläche statt NavigationLink: Der Weg führt über den Router, wie bei Widgets und Mitteilungen.
        Button {
            router.overviewPath.append(.list(scope))
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text("\(value)")
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .contentTransition(.numericText())
                    if let symbol {
                        Spacer(minLength: 0)
                        Image(systemName: symbol)
                            .font(.body.weight(.medium))
                            .foregroundStyle(symbolTint)
                    }
                }
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(titleTint)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, inset)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(AppText.entries(value))")
    }
}
