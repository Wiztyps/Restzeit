import RestzeitCore
import SwiftData
import SwiftUI

/// Überschrift eines Zeitabschnitts, gemeinsam für „Alles“ und die Seiten hinter den Kennzahlen.
/// Ab zwei überfälligen Aufgaben lassen sich mit einem Tipp alle auf heute verschieben.
struct GroupTitle: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    let group: OverviewGroup
    /// Die Einträge des Abschnitts.
    let items: [CountdownItem]

    var body: some View {
        if group.kind == .overdue && items.count > 1 {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                SectionTitle(title: group.kind.title, tint: theme.over)
                Button(L("Alles auf heute", "Move all to today")) {
                    withAnimation { ItemFeedback.moveToToday(items, context: context, toasts: toasts) }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
                .lineLimit(1)
                Text(verbatim: "\(items.count)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(theme.ink2)
                    .accessibilityLabel(AppText.entries(items.count))
            }
            .textCase(nil)
        } else {
            SectionTitle(
                title: group.kind.title,
                detail: group.kind == .fresh ? nil : "\(items.count)",
                tint: group.kind == .fresh ? theme.accent : (group.kind == .overdue ? theme.over : nil)
            )
        }
    }
}
