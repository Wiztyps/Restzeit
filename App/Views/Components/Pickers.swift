import RestzeitCore
import SwiftUI

/// Auswahl eines SF Symbols.
struct SymbolPickerView: View {
    @Binding var selection: String
    let colorHex: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    private var columns: [GridItem] { [GridItem(.adaptive(minimum: 52), spacing: 12)] }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(SymbolCatalog.symbols, id: \.self) { symbol in
                    Button {
                        selection = symbol
                        dismiss()
                    } label: {
                        ItemIcon(symbol: symbol, colorHex: selection == symbol ? colorHex : "#5F6875", size: 52)
                            .overlay {
                                if selection == symbol {
                                    RoundedRectangle(cornerRadius: 52 * 0.28 + 3, style: .continuous)
                                        .stroke(Color.list(colorHex), lineWidth: 2)
                                        .padding(-4)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(symbol)
                    .accessibilityAddTraits(selection == symbol ? .isSelected : [])
                }
            }
            .padding()
        }
        .background(theme.page.ignoresSafeArea())
        .navigationTitle(L("Symbol", "Symbol"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Farbauswahl als Reihe von Kreisen. `nil` steht für „Automatisch“ (z. B. Listenfarbe).
struct ColorPaletteRow: View {
    @Environment(\.theme) private var theme
    @Binding var selection: String?
    var allowsAutomatic = true
    var automaticHex: String = ColorPalette.brandHex

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                if allowsAutomatic {
                    swatch(hex: automaticHex, isSelected: selection == nil, label: L("Automatisch", "Automatic")) {
                        selection = nil
                    }
                    .overlay {
                        Image(systemName: "a.circle.fill")
                            .font(.caption)
                            .foregroundStyle(theme.card)
                            .allowsHitTesting(false)
                    }
                }
                ForEach(choices, id: \.self) { hex in
                    swatch(hex: hex, isSelected: selection == hex, label: hex) {
                        selection = hex
                    }
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 5)
        }
    }

    /// Farben aus Version 1.0 oder aus dem Kalender bleiben wählbar.
    private var choices: [String] {
        guard let selection, !ColorPalette.hexValues.contains(selection) else { return ColorPalette.hexValues }
        return [selection] + ColorPalette.hexValues
    }

    private func swatch(hex: String, isSelected: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(Color.list(hex))
                .frame(width: 30, height: 30)
                .overlay {
                    Circle()
                        .stroke(theme.ink.opacity(isSelected ? 0.85 : 0), lineWidth: 2)
                        .padding(-4)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Auswahl der Zeitpunkte für Mitteilungen.
struct ReminderOffsetsView: View {
    @Environment(\.theme) private var theme
    @Binding var offsets: [Int]
    let isAllDay: Bool

    private var presets: [ReminderPresets.Preset] { isAllDay ? ReminderPresets.allDay : ReminderPresets.timed }

    var body: some View {
        List {
            Group {
                Section {
                    ForEach(presets) { preset in
                        row(preset.label, minutes: preset.minutes)
                    }
                } footer: {
                    Text(isAllDay
                         ? L("Bei ganztägigen Terminen kommt die Mitteilung zur eingestellten Uhrzeit (Einstellungen, Mitteilungen).",
                             "For all-day dates, the notification arrives at the time set in Settings, Notifications.")
                         : L("Die Mitteilung kommt entsprechend vor der Uhrzeit des Termins.",
                             "The notification arrives that long before the time of the event."))
                }
                let custom = offsets.filter { minutes in !presets.contains { $0.minutes == minutes } }
                if !custom.isEmpty {
                    Section(L("Weitere", "Other")) {
                        ForEach(custom, id: \.self) { row(ReminderPresets.label(for: $0, isAllDay: isAllDay), minutes: $0) }
                    }
                }
                Section {
                    Button(L("Keine Mitteilung", "No notification"), role: .destructive) { offsets = [] }
                        .disabled(offsets.isEmpty)
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Mitteilungen", "Notifications"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: String, minutes: Int) -> some View {
        Button {
            toggle(minutes)
        } label: {
            HStack {
                Text(title).foregroundStyle(theme.ink)
                Spacer()
                if offsets.contains(minutes) {
                    Image(systemName: "checkmark")
                        .foregroundStyle(theme.accent)
                        .fontWeight(.semibold)
                }
            }
        }
        .accessibilityAddTraits(offsets.contains(minutes) ? .isSelected : [])
    }

    private func toggle(_ minutes: Int) {
        if let index = offsets.firstIndex(of: minutes) {
            offsets.remove(at: index)
        } else {
            offsets.append(minutes)
            offsets.sort()
        }
    }
}

extension ReminderPresets {
    /// „Am Tag selbst, 1 Tag vorher“ bzw. „Keine“.
    static func summary(for offsets: [Int], isAllDay: Bool) -> String {
        guard !offsets.isEmpty else { return L("Keine", "None") }
        return offsets.sorted().map { label(for: $0, isAllDay: isAllDay) }.joined(separator: ", ")
    }
}
