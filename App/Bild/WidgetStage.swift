#if DEBUG
import RestzeitCore
import SwiftData
import SwiftUI
import WidgetKit

/// Nur im Zweig für die Store-Bilder: die echten Widgets mit den Beispieldaten in Originalgröße, an derselben Stelle
/// wie auf dem Home-Bildschirm eines iPhone Pro.
struct WidgetStage: View {
    @Query private var items: [CountdownItem]
    @Query private var categories: [ItemCategory]
    private let now = Date.now

    var body: some View {
        let snapshot = DerivedData.snapshot(items: items, categories: categories)
        let theme = AppTheme.selected
        Color.white
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    if let trip = snapshot.items.first(where: { $0.title == L("Urlaub am Gardasee", "Trip to Lake Garda") }) {
                        frame(RunningTimeWidgetView(entry: RunningTimeProvider().entry(for: trip, at: now, style: snapshot.countdownStyle)),
                              family: .systemMedium, height: 494.0 / 3, color: theme.main)
                            .offset(x: 79.0 / 3, y: 269.0 / 3)
                    }
                    frame(UpcomingWidgetView(entry: upcoming(in: snapshot)), family: .systemLarge, height: 1094.0 / 3, color: theme.card)
                        .offset(x: 79.0 / 3, y: 873.0 / 3)
                }
            }
            .ignoresSafeArea()
    }

    private func upcoming(in snapshot: WidgetSnapshot) -> UpcomingEntry {
        let calendar = WidgetData.calendar
        let list = snapshot.upcoming(now: now, calendar: calendar, categoryID: nil, filter: UpcomingWidgetIntent().kind.coreFilter)
        return UpcomingEntry(
            date: now, title: L("Anstehend", "Coming up"),
            items: WidgetListPlanner.arranged(list, now: now, calendar: calendar, undated: 1),
            style: snapshot.countdownStyle, isAvailable: true
        )
    }

    private func frame(_ widget: some View, family: WidgetFamily, height: CGFloat, color: Color) -> some View {
        widget
            .environment(\.bildFamilie, family)
            .padding(18)
            .frame(width: 1048.0 / 3, height: height)
            .background(color)
    }
}

private struct BildFamilieKey: EnvironmentKey {
    static let defaultValue = WidgetFamily.systemMedium
}

extension EnvironmentValues {
    /// `widgetFamily` lässt sich außerhalb eines Widgets nicht setzen.
    var bildFamilie: WidgetFamily {
        get { self[BildFamilieKey.self] }
        set { self[BildFamilieKey.self] = newValue }
    }
}
#endif
