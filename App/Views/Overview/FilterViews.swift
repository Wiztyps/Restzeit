import RestzeitCore
import SwiftUI

/// Knopf in der Leiste, öffnet `ListSettingsSheet`. Gefüllt heißt: Es ist gerade nicht alles zu sehen.
struct FilterButton: View {
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(L("Ein- und ausblenden", "Show and hide"),
                  systemImage: isActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityValue(isActive ? L("Nicht alles zu sehen", "Not everything is shown") : "")
    }
}

/// Steht am Ende von Übersicht und Kalender, solange etwas ausgeblendet ist.
struct FilterHint: View {
    @Environment(\.theme) private var theme
    let hiddenLists: Int
    /// Aus, wenn Ereignisse nur im Kalender stehen.
    var showsEvents = true
    let action: () -> Void

    var body: some View {
        Section {
            Button(action: action) {
                Label(text, systemImage: "eye.slash")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.ink2)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .bareRow()
        }
    }

    private var text: String {
        var parts: [String] = []
        if hiddenLists > 0 {
            parts.append(hiddenLists == 1 ? L("1 Liste ausgeblendet", "1 list hidden") : L("\(hiddenLists) Listen ausgeblendet", "\(hiddenLists) lists hidden"))
        }
        if !showsEvents { parts.append(L("Ereignisse nur im Kalender", "Events only in the calendar")) }
        return parts.joined(separator: ", ")
    }
}
