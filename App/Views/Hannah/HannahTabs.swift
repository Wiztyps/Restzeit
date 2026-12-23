import RestzeitCore
import SwiftData
import SwiftUI

/// Aufbau der App im Spielmodus: Die Liste ist eine Schlange, Erledigtes bringt Punkte.
struct HannahTabs: View {
    @Binding var selection: TabID

    var body: some View {
        TabView(selection: $selection) {
            Tab(value: TabID.overview) {
                SnakeScreen()
            } label: {
                // SF Symbols kennt keine Schlange, deshalb ein eigenes Bild.
                Label(L("Schlange", "Snake"), image: "TabSchlange")
            }
            Tab(L("Kalender", "Calendar"), systemImage: "calendar", value: TabID.calendar) {
                CalendarScreen()
            }
            Tab(L("Belohnung", "Rewards"), systemImage: "gift.fill", value: TabID.rewards) {
                RewardsScreen()
            }
            Tab(L("Mehr", "More"), systemImage: "ellipsis", value: TabID.settings) {
                SettingsScreen()
            }
        }
    }
}

/// Punktestand als Kapsel.
struct PointsBadge: View {
    @Environment(\.theme) private var theme
    let points: Int

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "star.fill")
                .font(.footnote)
                .foregroundStyle(theme.accent)
            Text(AppFormat.number(points))
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(theme.ink)
                .contentTransition(.numericText())
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(theme.card, in: Capsule())
        .animation(.snappy, value: points)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("\(points) Punkte", "\(points) points"))
    }
}

/// Weg zur nächsten Belohnung.
struct GoalCard: View {
    @Environment(\.theme) private var theme
    let reward: RewardItem
    let points: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: reward.symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.accent)
                .frame(width: 44, height: 44)
                .background(theme.fill, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(reward.name)
                    .font(.headline)
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                PointsBar(fraction: Double(points) / Double(max(1, reward.cost)))
            }
            VStack(alignment: .trailing, spacing: 0) {
                if points >= reward.cost {
                    Text(L("geschafft", "done")).font(.headline).foregroundStyle(theme.good)
                } else {
                    Text(L("noch", "still")).font(.caption.weight(.semibold)).foregroundStyle(theme.ink2)
                    Text("\(reward.cost - points)").font(.title3.weight(.heavy)).monospacedDigit().foregroundStyle(theme.ink)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct PointsBar: View {
    @Environment(\.theme) private var theme
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(theme.fill)
            Capsule().fill(theme.main).frame(width: max(9, proxy.size.width * min(1, max(0, fraction))))
        }
        .frame(height: 9)
        .animation(.snappy, value: fraction)
        .accessibilityHidden(true)
    }
}
