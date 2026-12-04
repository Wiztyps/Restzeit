import RestzeitCore
import SwiftData
import SwiftUI

/// Farbiges Symbol eines Eintrags.
struct ItemIcon: View {
    let symbol: String
    let colorHex: String
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color(hex: colorHex).gradient, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Kompakte Restzeit: große Zahl mit Einheit.
struct CountdownBadgeView: View {
    let badge: CountdownBadgeText
    let tint: Color

    var body: some View {
        VStack(spacing: 0) {
            Text(badge.value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if !badge.unit.isEmpty {
                Text(badge.unit)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(tint)
        .frame(minWidth: 50)
    }
}

/// Fortschrittsring (verstrichener Anteil des Intervalls).
struct ProgressRing: View {
    let progress: Double
    let tint: Color
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityElement()
        .accessibilityLabel("Fortschritt")
        .accessibilityValue("\(Int((progress * 100).rounded())) Prozent")
    }
}

/// Zeile in Listen (Übersicht, Kalender).
struct ItemRow: View {
    let item: CountdownItem
    let now: Date
    var style: CountdownStyle = .days
    var showsCompleteButton = true

    var body: some View {
        let calendar = AppFormat.calendar
        let schedule = item.schedule
        let state = schedule.state(now: now, calendar: calendar)
        let due = schedule.effectiveDueDate(now: now, calendar: calendar)
        let tint = state.tint(dayDelta: calendar.dayDistance(from: now, to: due))

        HStack(spacing: 12) {
            ItemIcon(symbol: item.symbolName, colorHex: item.displayColorHex)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)
                Text(Countdown.phrase(for: schedule, now: now, calendar: calendar, style: style))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(tint)
                Text(detailLine(due: due, schedule: schedule))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            CountdownBadgeView(badge: Countdown.badge(for: schedule, now: now, calendar: calendar), tint: tint)
            if showsCompleteButton && item.kind == .task && !item.isCompleted {
                CompleteButton(item: item)
            }
        }
        .padding(.vertical, 2)
    }

    private func detailLine(due: Date, schedule: ItemSchedule) -> String {
        var parts = [AppFormat.listDate(due, isAllDay: schedule.isAllDay, now: now)]
        if schedule.rule.isRepeating {
            parts.append(GermanText.ruleDescription(schedule.rule))
        }
        if let category = item.category?.name, !category.isEmpty {
            parts.append(category)
        }
        return parts.joined(separator: " · ")
    }
}

/// Kreis zum Abhaken einer Aufgabe.
struct CompleteButton: View {
    let item: CountdownItem
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts
    @State private var isChecking = false

    var body: some View {
        Button {
            guard !isChecking else { return }
            isChecking = true
            let target = item
            let context = self.context
            let toasts = self.toasts
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                ItemFeedback.complete(target, context: context, toasts: toasts)
                isChecking = false
            }
        } label: {
            Image(systemName: isChecking ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isChecking ? Color.green : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .sensoryFeedback(.success, trigger: isChecking) { _, newValue in newValue }
        .accessibilityLabel("Als erledigt markieren")
    }
}

/// Aktionen mit Rückmeldung und „Rückgängig“.
@MainActor
enum ItemFeedback {
    static func complete(_ item: CountdownItem, at date: Date = .now, context: ModelContext, toasts: ToastCenter) {
        let title = item.title
        let isAllDay = item.isAllDay
        guard let outcome = ItemActions.complete(item, at: date, in: context) else { return }
        let message: String
        if let next = outcome.nextDueDate {
            message = "Erledigt · nächster Termin \(AppFormat.listDate(next, isAllDay: isAllDay))"
        } else {
            message = "„\(title)“ erledigt"
        }
        toasts.show(message, actionTitle: "Rückgängig") {
            ItemActions.undoLastCompletion(item, in: context)
        }
    }

    static func skip(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let isAllDay = item.isAllDay
        guard let next = ItemActions.skip(item, in: context) else { return }
        toasts.show(
            "Übersprungen · nächster Termin \(AppFormat.listDate(next, isAllDay: isAllDay))",
            systemImage: "forward.fill",
            actionTitle: "Rückgängig"
        ) {
            ItemActions.undoLastCompletion(item, in: context)
        }
    }

    static func delete(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        let record = item.record
        let title = item.title
        ItemActions.delete(item, in: context)
        toasts.show("„\(title)“ gelöscht", systemImage: "trash.fill", actionTitle: "Rückgängig") {
            ItemActions.reinsert(record, in: context)
        }
    }

    static func togglePin(_ item: CountdownItem, context: ModelContext, toasts: ToastCenter) {
        ItemActions.togglePin(item, in: context)
        toasts.show(item.isPinned ? "Angeheftet" : "Nicht mehr angeheftet", systemImage: item.isPinned ? "pin.fill" : "pin.slash")
    }
}

/// Kontextmenü für Einträge (Übersicht und Kalender).
struct ItemContextMenu: View {
    let item: CountdownItem
    let onEdit: () -> Void
    @Environment(\.modelContext) private var context
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        Button {
            onEdit()
        } label: {
            Label("Bearbeiten", systemImage: "pencil")
        }
        if item.kind == .task && !item.isCompleted {
            Button {
                ItemFeedback.complete(item, context: context, toasts: toasts)
            } label: {
                Label("Erledigt", systemImage: "checkmark.circle")
            }
            if item.rule.isRepeating {
                Button {
                    ItemFeedback.skip(item, context: context, toasts: toasts)
                } label: {
                    Label("Termin überspringen", systemImage: "forward")
                }
            }
        }
        Button {
            ItemFeedback.togglePin(item, context: context, toasts: toasts)
        } label: {
            Label(item.isPinned ? "Nicht mehr anheften" : "Anheften", systemImage: item.isPinned ? "pin.slash" : "pin")
        }
        Button {
            ItemActions.duplicate(item, in: context)
            toasts.show("Kopie erstellt", systemImage: "plus.square.on.square")
        } label: {
            Label("Duplizieren", systemImage: "plus.square.on.square")
        }
        Divider()
        Button(role: .destructive) {
            ItemFeedback.delete(item, context: context, toasts: toasts)
        } label: {
            Label("Löschen", systemImage: "trash")
        }
    }
}
