import RestzeitCore
import SwiftUI

/// Karte unter dem Umschalter: Kennzahlen („Alles“) oder vier Kacheln („Listen“).
///
/// Beides ist dieselbe Zeile. Ihre Höhe geben immer die Kennzahlen vor, ihre Rundung iOS. So bleibt beim Wechsel alles
/// darunter an seinem Platz, auch mit großer Schrift.
struct OverviewHead: View {
    @Environment(\.theme) private var theme
    let entries: [OverviewEntry]
    let now: Date
    let mode: OverviewMode

    var body: some View {
        let counts = OverviewPlanner.counts(entries, now: now, calendar: AppFormat.calendar)
        SummaryBar(counts: counts)
            .shown(mode == .all)
            .overlay {
                ListTiles(counts: counts)
                    .shown(mode == .lists)
            }
            .animation(.easeOut(duration: 0.18), value: mode)
            .listRowInsets(EdgeInsets())
            .listRowBackground(HeadCard(theme: theme, isSplit: mode == .lists))
            .listRowSeparator(.hidden)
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

/// Fläche hinter den Feldern: ein ruhiger Block in der Themenfarbe oder dieselbe Karte in vier Stücken.
/// Die äußeren Ecken bleiben eckig, iOS rundet sie wie bei jeder Karte.
private struct HeadCard: View {
    let theme: AppTheme
    let isSplit: Bool

    var body: some View {
        ZStack {
            theme.main
                .opacity(isSplit ? 0 : 1)
            TileGrid { index in
                UnevenRoundedRectangle(
                    topLeadingRadius: index == 0 ? 0 : 8, bottomLeadingRadius: index == 2 ? 0 : 8,
                    bottomTrailingRadius: index == 3 ? 0 : 8, topTrailingRadius: index == 1 ? 0 : 8, style: .continuous
                )
                .fill(index == 0 ? theme.main : theme.card)
            }
            .opacity(isSplit ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.18), value: isSplit)
    }
}

/// Zwei mal zwei Felder. Kacheln und ihre Flächen benutzen dasselbe Raster und liegen deshalb genau übereinander.
private struct TileGrid<Content: View>: View {
    @ViewBuilder let content: (Int) -> Content

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 5) {
                content(0)
                content(1)
            }
            HStack(spacing: 5) {
                content(2)
                content(3)
            }
        }
    }
}

/// Feld der Karte: Antippen zeigt die Einträge dahinter.
private struct HeadButton<Content: View>: View {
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
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(AppText.entries(value))")
    }
}

/// „Alles“: überfällig, heute, in sieben Tagen.
private struct SummaryBar: View {
    @Environment(\.theme) private var theme
    let counts: OverviewCounts

    var body: some View {
        HStack(spacing: 0) {
            cell(.overdue, L("Überfällig", "Overdue"), counts.overdue, isAlert: counts.overdue > 0)
            divider
            cell(.today, L("Heute", "Today"), counts.today)
            divider
            cell(.week, L("In 7 Tagen", "Next 7 days"), counts.week)
        }
    }

    private var divider: some View {
        Rectangle().fill(theme.main2).frame(width: 1, height: 44)
    }

    private func cell(_ scope: ListScope, _ title: String, _ value: Int, isAlert: Bool = false) -> some View {
        HeadButton(scope: scope, title: title, value: value) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(value)")
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(isAlert ? theme.signal : theme.onMain)
                    .contentTransition(.numericText())
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.onMain.opacity(0.88))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// „Listen“: vier Kacheln für schnelle Fragen, wie in der Erinnerungen-App.
private struct ListTiles: View {
    @Environment(\.theme) private var theme
    let counts: OverviewCounts

    var body: some View {
        TileGrid { index in
            switch index {
            case 0: tile(.today, counts.today, "sun.max", symbolTint: theme.signal, isMain: true)
            case 1: tile(.overdue, counts.overdue, "exclamationmark.circle", symbolTint: counts.overdue > 0 ? theme.over : theme.accent)
            case 2: tile(.unscheduled, counts.unscheduled, "tray", symbolTint: theme.accent)
            default: tile(.all, counts.active, "list.bullet", symbolTint: theme.accent)
            }
        }
    }

    private func tile(_ scope: ListScope, _ value: Int, _ symbol: String, symbolTint: Color, isMain: Bool = false) -> some View {
        HeadButton(scope: scope, title: scope.title, value: value) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(symbolTint)
                    .frame(width: 20)
                Text(scope.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isMain ? theme.onMain : theme.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(value)")
                    .font(.body.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(isMain ? theme.onMain : theme.ink)
                    .contentTransition(.numericText())
                    .layoutPriority(1)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
