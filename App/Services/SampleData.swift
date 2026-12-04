import Foundation
import RestzeitCore
import SwiftData

/// Beispieldaten zum Ausprobieren (lassen sich in den Einstellungen wieder entfernen).
@MainActor
enum SampleData {
    static let sourcePrefix = "sample:"

    static func hasSampleItems(in context: ModelContext) -> Bool {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        return items.contains { ($0.sourceIdentifier ?? "").hasPrefix(sourcePrefix) }
    }

    static func remove(from context: ModelContext) {
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        for item in items where (item.sourceIdentifier ?? "").hasPrefix(sourcePrefix) {
            context.delete(item)
        }
        ItemActions.save(context)
    }

    static func insert(into context: ModelContext, now: Date = .now) {
        let calendar = AppFormat.calendar
        let today = calendar.noon(of: now)

        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        func month(_ offset: Int, from date: Date) -> Date {
            calendar.adding(.month, value: offset, to: date)
        }

        // Kategorien (vorhandene gleichen Namens werden wiederverwendet).
        let existing = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        var nextSort = (existing.map(\.sortOrder).max() ?? -1) + 1
        func category(_ name: String, _ hex: String, _ symbol: String) -> ItemCategory {
            if let match = existing.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
                return match
            }
            let created = ItemCategory(name: name, colorHex: hex, symbolName: symbol, sortOrder: nextSort)
            nextSort += 1
            context.insert(created)
            return created
        }
        let personal = category("Persönlich", "#5E5CE6", "heart.fill")
        let household = category("Haushalt", "#34C759", "house.fill")
        let finance = category("Finanzen", "#FF9500", "eurosign.circle.fill")
        let car = category("Auto", "#0A84FF", "car.fill")
        let health = category("Gesundheit", "#FF2D55", "cross.case.fill")

        var counter = 0
        @discardableResult
        func add(
            _ title: String,
            _ schedule: ItemSchedule,
            symbol: String,
            category: ItemCategory,
            notes: String = "",
            pinned: Bool = false,
            history: [(completed: Date, due: Date)] = []
        ) -> CountdownItem {
            counter += 1
            let item = CountdownItem(
                title: title,
                schedule: schedule,
                notes: notes,
                symbolName: symbol,
                reminderOffsets: AppSettings.defaultOffsets(isAllDay: schedule.isAllDay),
                isPinned: pinned
            )
            item.sourceIdentifier = "\(sourcePrefix)\(counter)"
            item.sourceName = "Beispiel"
            context.insert(item)
            item.category = category
            for entry in history {
                let record = CompletionRecord(completedAt: entry.completed, dueDate: entry.due)
                context.insert(record)
                record.item = item
            }
            return item
        }

        // Geburtstag: jährlich, Anker im Geburtsjahr („wird 35“).
        let birthday = day(23)
        let birthYear = calendar.component(.year, from: birthday) - 35
        var birthComponents = calendar.dateComponents([.month, .day], from: birthday)
        birthComponents.year = birthYear
        birthComponents.hour = 12
        let birthAnchor = calendar.date(from: birthComponents) ?? birthday
        add(
            "Geburtstag Anna",
            ItemSchedule(kind: .event, dueDate: birthday, rule: RepeatRule(mode: .fixed, interval: 1, unit: .year), anchorDate: birthAnchor),
            symbol: "gift.fill",
            category: personal,
            notes: "Geschenkidee: Fotobuch vom letzten Sommer."
        )

        add(
            "Urlaub am Gardasee",
            ItemSchedule(kind: .event, dueDate: day(47)),
            symbol: "beach.umbrella.fill",
            category: personal,
            pinned: true
        )

        var concert = calendar.date(on: day(9), hour: 20, minute: 0)
        if concert < now { concert = calendar.date(byAdding: .day, value: 1, to: concert) ?? concert }
        add(
            "Konzert in der Stadthalle",
            ItemSchedule(kind: .event, dueDate: concert, isAllDay: false),
            symbol: "music.note",
            category: personal
        )

        add(
            "Rauchfrei",
            ItemSchedule(kind: .event, dueDate: day(-400)),
            symbol: "lungs.fill",
            category: health,
            notes: "Zeigt, wie lange ein Ereignis zurückliegt."
        )

        // Ab Erledigung: 12 Monate nach dem letzten Ölwechsel.
        let lastOilChange = day(-300)
        add(
            "Ölwechsel",
            ItemSchedule(
                kind: .task,
                dueDate: month(12, from: lastOilChange),
                rule: RepeatRule(mode: .afterCompletion, interval: 12, unit: .month),
                anchorDate: month(12, from: lastOilChange),
                lastCompletedAt: lastOilChange
            ),
            symbol: "car.fill",
            category: car,
            history: [(lastOilChange, day(-305))]
        )

        // Überfällig: bleibt offen, bis sie erledigt wird.
        let lastFilter = month(-2, from: day(-3))
        add(
            "Wasserfilter wechseln",
            ItemSchedule(
                kind: .task,
                dueDate: day(-3),
                rule: RepeatRule(mode: .afterCompletion, interval: 2, unit: .month),
                anchorDate: day(-3),
                lastCompletedAt: lastFilter
            ),
            symbol: "drop.fill",
            category: household,
            history: [(lastFilter, calendar.date(byAdding: .day, value: -1, to: lastFilter) ?? lastFilter)]
        )

        // Fester Rhythmus: immer am 1. des Monats.
        var firstComponents = calendar.dateComponents([.year, .month], from: today)
        firstComponents.day = 1
        firstComponents.hour = 12
        let thisFirst = calendar.date(from: firstComponents) ?? today
        let nextFirst = month(1, from: thisFirst)
        let rentHistory: [(completed: Date, due: Date)] = (1...4).map { back in
            let due = month(-back + 1, from: thisFirst)
            let delay = back == 3 ? 2 : 0
            return (calendar.date(byAdding: .day, value: delay, to: due) ?? due, due)
        }
        add(
            "Miete überweisen",
            ItemSchedule(
                kind: .task,
                dueDate: nextFirst,
                rule: RepeatRule(mode: .fixed, interval: 1, unit: .month),
                anchorDate: month(-12, from: thisFirst),
                lastCompletedAt: rentHistory.first?.completed
            ),
            symbol: "eurosign.circle.fill",
            category: finance,
            history: rentHistory
        )

        // Wöchentlich, heute fällig.
        let plantHistory: [(completed: Date, due: Date)] = (1...6).map { week in
            let due = day(-7 * week)
            let delay = (week == 2 || week == 5) ? 1 : 0
            return (calendar.date(byAdding: .day, value: delay, to: due) ?? due, due)
        }
        add(
            "Pflanzen gießen",
            ItemSchedule(
                kind: .task,
                dueDate: today,
                rule: RepeatRule(mode: .fixed, interval: 1, unit: .week),
                anchorDate: day(-70),
                lastCompletedAt: plantHistory.first?.completed
            ),
            symbol: "leaf.fill",
            category: household,
            history: plantHistory
        )

        add(
            "Rauchmelder testen",
            ItemSchedule(
                kind: .task,
                dueDate: day(12),
                rule: RepeatRule(mode: .fixed, interval: 1, unit: .year),
                anchorDate: calendar.adding(.year, value: -2, to: day(12))
            ),
            symbol: "smoke.fill",
            category: household
        )

        let lastDentist = day(-86)
        add(
            "Zahnarzt-Kontrolle",
            ItemSchedule(
                kind: .task,
                dueDate: month(6, from: lastDentist),
                rule: RepeatRule(mode: .afterCompletion, interval: 6, unit: .month),
                anchorDate: month(6, from: lastDentist),
                lastCompletedAt: lastDentist
            ),
            symbol: "cross.case.fill",
            category: health,
            history: [(lastDentist, lastDentist)]
        )

        // Einmalige Frist: nächster 31. Juli.
        var taxComponents = calendar.dateComponents([.year], from: today)
        taxComponents.month = 7
        taxComponents.day = 31
        taxComponents.hour = 12
        var taxDeadline = calendar.date(from: taxComponents) ?? day(200)
        if taxDeadline <= today { taxDeadline = calendar.adding(.year, value: 1, to: taxDeadline) }
        add(
            "Steuererklärung abgeben",
            ItemSchedule(kind: .task, dueDate: taxDeadline),
            symbol: "doc.text.fill",
            category: finance
        )

        ItemActions.save(context)
    }
}
