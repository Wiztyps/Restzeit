import RestzeitCore
import SwiftUI

/// Auswahl eines SF Symbols.
struct SymbolPickerView: View {
    @Binding var selection: String
    let colorHex: String
    @Environment(\.dismiss) private var dismiss

    private var columns: [GridItem] { [GridItem(.adaptive(minimum: 52), spacing: 12)] }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(SymbolCatalog.symbols, id: \.self) { symbol in
                    Button {
                        selection = symbol
                        dismiss()
                    } label: {
                        ItemIcon(symbol: symbol, colorHex: selection == symbol ? colorHex : "#8E8E93", size: 52)
                            .overlay {
                                if selection == symbol {
                                    RoundedRectangle(cornerRadius: 52 * 0.28 + 3, style: .continuous)
                                        .stroke(Color(hex: colorHex), lineWidth: 2)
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
        .navigationTitle("Symbol")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Farbauswahl als Reihe von Kreisen. `nil` steht für „Automatisch“ (z. B. Kategoriefarbe).
struct ColorPaletteRow: View {
    @Binding var selection: String?
    var allowsAutomatic = true
    var automaticHex: String = ColorPalette.brandHex

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                if allowsAutomatic {
                    swatch(hex: automaticHex, isSelected: selection == nil, label: "Automatisch") {
                        selection = nil
                    }
                    .overlay {
                        Image(systemName: "a.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .allowsHitTesting(false)
                    }
                }
                ForEach(ColorPalette.hexValues, id: \.self) { hex in
                    swatch(hex: hex, isSelected: selection == hex, label: hex) {
                        selection = hex
                    }
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
        }
    }

    private func swatch(hex: String, isSelected: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 30, height: 30)
                .overlay {
                    Circle()
                        .stroke(Color.primary.opacity(isSelected ? 0.8 : 0), lineWidth: 2)
                        .padding(-4)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Auswahl der Erinnerungszeitpunkte.
struct ReminderOffsetsView: View {
    @Binding var offsets: [Int]
    let isAllDay: Bool

    var body: some View {
        List {
            Section {
                ForEach(isAllDay ? ReminderPresets.allDay : ReminderPresets.timed) { preset in
                    Button {
                        toggle(preset.minutes)
                    } label: {
                        HStack {
                            Text(preset.label)
                                .foregroundStyle(.primary)
                            Spacer()
                            if offsets.contains(preset.minutes) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                                    .fontWeight(.semibold)
                            }
                        }
                    }
                }
            } footer: {
                Text(isAllDay
                     ? "Bei ganztägigen Terminen kommt die Mitteilung zur eingestellten Uhrzeit (Einstellungen → Erinnerungen)."
                     : "Die Mitteilung kommt entsprechend vor der Uhrzeit des Termins.")
            }

            let custom = offsets.filter { minutes in
                !(isAllDay ? ReminderPresets.allDay : ReminderPresets.timed).contains { $0.minutes == minutes }
            }
            if !custom.isEmpty {
                Section("Weitere") {
                    ForEach(custom, id: \.self) { minutes in
                        Button {
                            toggle(minutes)
                        } label: {
                            HStack {
                                Text(ReminderPresets.label(for: minutes, isAllDay: isAllDay))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
            }

            Section {
                Button("Keine Erinnerung", role: .destructive) {
                    offsets = []
                }
                .disabled(offsets.isEmpty)
            }
        }
        .navigationTitle("Erinnerungen")
        .navigationBarTitleDisplayMode(.inline)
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
        guard !offsets.isEmpty else { return "Keine" }
        return offsets.sorted().map { label(for: $0, isAllDay: isAllDay) }.joined(separator: ", ")
    }
}

/// Filter-Chip in der Übersicht.
struct FilterChip: View {
    let title: String
    var systemImage: String?
    var colorHex: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let colorHex {
                    Circle()
                        .fill(Color(hex: colorHex))
                        .frame(width: 8, height: 8)
                }
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                Capsule().fill(isSelected ? Color.brand : Color(.secondarySystemFill))
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Rückmeldung am unteren Bildschirmrand.
struct ToastOverlay: View {
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        ZStack {
            if let toast = toasts.current {
                HStack(spacing: 12) {
                    Image(systemName: toast.systemImage)
                        .foregroundStyle(Color.brand)
                    Text(toast.message)
                        .font(.subheadline)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let actionTitle = toast.actionTitle {
                        Button(actionTitle) {
                            toasts.performAction()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.brand)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
                .padding(.horizontal, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(toast.id)
                .onTapGesture { toasts.dismiss() }
            }
        }
        .animation(.spring(duration: 0.35), value: toasts.current?.id)
    }
}
