import ActivityKit
import Foundation
import RestzeitCore
import UIKit

/// Countdown auf dem Sperrbildschirm für den nächsten Termin mit Uhrzeit.
///
/// Ab iOS 26 plant iOS den Beginn selbst, davor startet er, wenn die App kurz vor dem Termin geöffnet wird. Beides geht
/// nur, solange die App im Vordergrund ist. Wann welcher Termin dran ist, entscheidet `LiveCountdownPlanner`.
@MainActor
enum LiveCountdown {
    private typealias Running = Activity<CountdownAttributes>

    /// Ein Termin, der in Frage kommt.
    struct Candidate {
        let itemID: UUID
        let due: Date
        let state: CountdownAttributes.ContentState
    }

    private static let islandKey = "hasDynamicIsland"
    private static var task: Task<Void, Never>?
    /// In diesem Lauf der App gestartet, nach Schlüssel. Beendete, aber noch sichtbare Countdowns stehen nicht sicher in
    /// `activities`, und auch sie sollen verschwinden, sobald etwas erledigt ist.
    private static var started: [String: Running] = [:]

    private static var canSchedule: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    /// Erklärung in den Einstellungen.
    static var summary: String {
        canSchedule
            ? L("Läuft in den letzten 2 Stunden vor einem Termin mit Uhrzeit.", "Runs during the last 2 hours before a date with a time.")
            : L("Beginnt, wenn du die App in den letzten 4 Stunden vor einem Termin mit Uhrzeit öffnest.",
                "Starts when you open the app within 4 hours before a date with a time.")
    }

    /// Wann die App im Hintergrund laufen sollte, damit ein Countdown zum Termin verschwindet: kurz nach dem Beginn eines
    /// geplanten (dann lässt sich sein Ende festlegen), bei einem laufenden kurz nach dem Termin.
    static var nextRefresh: Date? {
        Running.activities.compactMap { activity -> Date? in
            if isPending(activity) { return activity.attributes.start.addingTimeInterval(60) }
            return activity.activityState == .active ? activity.attributes.due.addingTimeInterval(60) : nil
        }
        .filter { $0 > .now }.min()
    }

    /// Termine mit Uhrzeit in den nächsten zwei Wochen, je nach Einstellung nur solche mit Mitteilung.
    static func candidates(_ items: [CountdownItem]) -> [Candidate] {
        let scope = AppSettings.countdownScope
        guard scope != .off else { return [] }
        let now = Date.now
        let end = now.addingTimeInterval(14 * 86_400)
        let hidden = AppSettings.hiddenLists
        return items.compactMap { item in
            guard item.hasDueDate, !item.isAllDay, !item.isCompleted, scope == .all || !item.reminderOffsets.isEmpty,
                  !hidden.hides(item) else { return nil }
            let due = item.effectiveDueDate(now: now)
            guard due > now, due < end else { return nil }
            return Candidate(itemID: item.id, due: due, state: CountdownAttributes.ContentState(
                title: item.title, place: item.location, symbolName: item.symbolName, isTask: item.kind == .task
            ))
        }
    }

    /// Bringt den Sperrbildschirm auf den Stand der Daten. Läufe folgen aufeinander, sonst gäbe es denselben Countdown zweimal.
    static func refresh(_ candidates: [Candidate]) async {
        let previous = task
        let current = Task {
            await previous?.value
            await run(candidates)
        }
        task = current
        await current.value
    }

    private static func run(_ candidates: [Candidate]) async {
        let now = Date.now
        let isAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
        let slots = LiveCountdownPlanner.slots(
            isAllowed ? candidates.map { (itemID: $0.itemID, due: $0.due) } : [], now: now, canSchedule: canSchedule
        )
        let states = Dictionary(candidates.map { ($0.itemID, $0.state) }, uniquingKeysWith: { first, _ in first })
        let wanted = Dictionary(slots.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        let canStart = UIApplication.shared.applicationState != .background
        // Was schon einmal lief, kommt nicht wieder: Wer es vom Sperrbildschirm wischt, will es dort nicht haben.
        var shown = AppSettings.stringSet(forKey: SettingsKey.shownCountdowns)

        let listed = Running.activities
        let known = Set(listed.map(\.id))
        for activity in listed + started.values.filter({ !known.contains($0.id) }) {
            let key = activity.attributes.key
            guard activity.activityState != .dismissed else { continue }
            guard let slot = wanted[key], let state = states[slot.itemID] else {
                // Erledigt, gelöscht, verschoben oder ausgeschaltet
                await activity.end(nil, dismissalPolicy: .immediate)
                started[key] = nil
                shown.remove(key)
                continue
            }
            let isOutdated = activity.content.state != state
            // „Beendet“ heißt: Er steht noch da und läuft, lässt sich aber nicht mehr ändern. Geplante ebenso.
            let isFixed = isPending(activity) || activity.activityState == .ended
            // Ein früherer Termin kam dazu oder fiel weg, dieser ist nun zu einer anderen Zeit dran.
            let isMoved = isPending(activity) ? abs(activity.attributes.start.timeIntervalSince(slot.start)) > 60 : slot.start > now
            if canStart && (isMoved || (isFixed && isOutdated)) {
                await activity.end(nil, dismissalPolicy: .immediate)
                started[key] = nil
                shown.remove(key)
            } else if !isFixed {
                let content = ActivityContent(state: state, staleDate: slot.due)
                if isOutdated { await activity.update(content) }
                await letGo(activity, content: content, due: slot.due, now: now)
            }
        }

        if canStart {
            for slot in slots where !shown.contains(slot.key) {
                guard let state = states[slot.itemID], await start(slot, state: state, now: now) else { break }
                shown.insert(slot.key)
            }
        }
        started = started.filter { $0.value.attributes.due > now }
        AppSettings.setStringSet(shown.filter { (LiveCountdownSlot.due(ofKey: $0) ?? .distantPast) > now }, forKey: SettingsKey.shownCountdowns)
    }

    private static func start(_ slot: LiveCountdownSlot, state: CountdownAttributes.ContentState, now: Date) async -> Bool {
        let attributes = CountdownAttributes(itemID: slot.itemID, start: slot.start, due: slot.due)
        let content = ActivityContent(state: state, staleDate: slot.due)
        do {
            if slot.start <= now {
                let activity = try Running.request(attributes: attributes, content: content)
                started[slot.key] = activity
                await letGo(activity, content: content, due: slot.due, now: now)
            } else if #available(iOS 26.0, *) {
                let title = state.title, time = AppFormat.dates.time(slot.due)
                // iOS verlangt hier einen Hinweis samt Ton. Er bleibt stumm, dafür gibt es die Mitteilungen.
                let alert = AlertConfiguration(title: "\(title)", body: "\(time)", sound: .named("Stille.wav"))
                started[slot.key] = try Running.request(
                    attributes: attributes, content: content, pushType: nil, style: .standard, alertConfiguration: alert, start: slot.start
                )
            }
            return true
        } catch {
            print("Countdown auf dem Sperrbildschirm nicht möglich: \(error.localizedDescription)")
            return false
        }
    }

    /// Lässt den Countdown zum Termin von selbst verschwinden, auch wenn die App nicht mehr läuft. In der Dynamic Island
    /// wäre er damit sofort weg, dort endet er erst beim nächsten Lauf der App.
    private static func letGo(_ activity: Running, content: ActivityContent<CountdownAttributes.ContentState>, due: Date, now: Date) async {
        guard !hasIsland, due.timeIntervalSince(now) <= LiveCountdownPlanner.reach else { return }
        await activity.end(content, dismissalPolicy: .after(due))
    }

    private static func isPending(_ activity: Running) -> Bool {
        if #available(iOS 26.0, *) { return activity.activityState == .pending }
        return false
    }

    /// iPhones mit Dynamic Island haben oben mehr Rand als solche mit Aussparung. Im Hintergrund gibt es kein Fenster,
    /// deshalb merkt sich die App den Wert.
    private static var hasIsland: Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let top = scenes.flatMap(\.windows).map(\.safeAreaInsets.top).max(), top > 0 {
            AppSettings.defaults.set(top > 51, forKey: islandKey)
        }
        return AppSettings.defaults.bool(forKey: islandKey)
    }
}

extension CountdownAttributes {
    var key: String { LiveCountdownSlot.key(itemID: itemID, due: due) }
}
