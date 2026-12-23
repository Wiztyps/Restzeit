import RestzeitCore
import SwiftData
import SwiftUI

/// „Zuletzt gelöscht“: 30 Tage lang lässt sich alles zurückholen.
struct TrashView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(ToastCenter.self) private var toasts
    @Query(sort: \DeletedEntry.deletedAt, order: .reverse) private var entries: [DeletedEntry]
    @State private var asksToEmpty = false

    var body: some View {
        List {
            Group {
                if entries.isEmpty {
                    EmptyHint(
                        title: L("Nichts gelöscht", "Nothing deleted"), systemImage: "trash",
                        message: L("Gelöschte Einträge bleiben 30 Tage lang hier.", "Deleted entries stay here for 30 days.")
                    )
                } else {
                    Section {
                        ForEach(entries) { TrashRow(entry: $0, onRestore: restore) }
                            .onDelete { offsets in TrashBin.delete(offsets.map { entries[$0] }, in: context) }
                    } footer: {
                        Text(L("Zurückgeholtes steht wieder da wie vorher, samt Verlauf und auf Wunsch auch im Kalender. Eingeladene Gäste lassen sich nicht wiederherstellen.",
                               "Restored entries are back just as before, with their history and, if connected, in your calendar. Invited guests cannot be restored."))
                    }
                }
            }
            .themedRows()
        }
        .themedList()
        .navigationTitle(L("Zuletzt gelöscht", "Recently deleted"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !entries.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            restoreAll()
                        } label: {
                            Label(L("Alle zurückholen", "Restore all"), systemImage: "arrow.uturn.backward")
                        }
                        Button(role: .destructive) {
                            asksToEmpty = true
                        } label: {
                            Label(L("Alle endgültig löschen", "Delete all permanently"), systemImage: "trash")
                        }
                    } label: {
                        Label(L("Mehr", "More"), systemImage: "ellipsis.circle")
                    }
                }
            }
        }
        .confirmationDialog(L("Endgültig löschen?", "Delete permanently?"), isPresented: $asksToEmpty, titleVisibility: .visible) {
            Button(L("Alle endgültig löschen", "Delete all permanently"), role: .destructive) { TrashBin.delete(entries, in: context) }
        } message: {
            Text(L("Danach lassen sich diese Einträge nicht mehr zurückholen.", "After that, these entries cannot be restored."))
        }
    }

    private func restore(_ entry: DeletedEntry) {
        let title = entry.title
        if TrashBin.restore(entry, in: context) {
            toasts.show(L("„\(title)“ zurückgeholt", "“\(title)” restored"), systemImage: "arrow.uturn.backward")
        } else {
            toasts.show(L("„\(title)“ lässt sich nicht mehr lesen", "“\(title)” can no longer be read"), systemImage: "exclamationmark.triangle")
        }
    }

    private func restoreAll() {
        let restored = entries.filter { TrashBin.restore($0, in: context) }.count
        toasts.show(L("\(AppText.entries(restored)) zurückgeholt", "\(AppText.entries(restored)) restored"), systemImage: "arrow.uturn.backward")
    }
}

private struct TrashRow: View {
    @Environment(\.theme) private var theme
    let entry: DeletedEntry
    let onRestore: (DeletedEntry) -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(L("Zurückholen", "Restore")) { onRestore(entry) }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
    }

    /// „5. Jan., 10:00 · Noch 27 Tage“
    private var detail: String {
        let left = TrashPolicy.text(deletedAt: entry.deletedAt, now: .now, calendar: AppFormat.calendar)
        guard let schedule = TrashBin.record(of: entry)?.schedule, schedule.hasDueDate else { return left }
        return "\(AppFormat.listDate(schedule.dueDate, isAllDay: schedule.isAllDay)) · \(left)"
    }
}
