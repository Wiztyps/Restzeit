import Foundation

// Abgleich mit Kalender und Erinnerungen in beide Richtungen – die reine Entscheidungslogik.
//
// Grundidee: Zu jedem verknüpften Eintrag merkt sich die App, wie er beim letzten Abgleich auf beiden
// Seiten aussah. Beim nächsten Mal zeigt der Vergleich feldweise, wer was geändert hat. Nur geänderte
// Felder wandern hinüber; hat sich dasselbe Feld auf beiden Seiten geändert, gewinnt die neuere Änderung.
// Weil beide Seiten getrennt gemerkt werden, stört es nicht, wenn eine Seite ein Feld gar nicht kennt
// (z. B. hat ein Kalendertermin keine Priorität).

/// Art des Gegenstücks.
public enum MirrorKind: String, Codable, Sendable, CaseIterable {
    case reminder
    case event
}

/// Felder, die abgeglichen werden.
public enum MirrorField: String, Codable, Sendable, CaseIterable {
    case title, notes, location, link, date, duration, rule, priority, completion
}

extension MirrorField {
    /// Beiwerk, das nicht ausmacht, um welchen Termin es geht.
    static let details: Set<MirrorField> = [.notes, .location, .link, .duration, .priority]
}

/// Inhalt eines Eintrags aus Sicht des Abgleichs.
public struct MirrorFields: Codable, Equatable, Sendable {
    public var title: String
    public var notes: String
    public var location: String
    public var link: String
    /// `nil` = ohne Termin.
    public var dueDate: Date?
    public var isAllDay: Bool
    public var durationMinutes: Int
    /// Nur `once` und `fixed` lassen sich im Kalender ausdrücken.
    public var rule: RepeatRule
    public var priority: ItemPriority
    public var isCompleted: Bool

    public init(
        title: String, notes: String = "", location: String = "", link: String = "", dueDate: Date? = nil,
        isAllDay: Bool = true, durationMinutes: Int = 0, rule: RepeatRule = .once,
        priority: ItemPriority = .none, isCompleted: Bool = false
    ) {
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        self.link = link.trimmingCharacters(in: .whitespacesAndNewlines)
        // Auf Minuten runden: Kalender und Erinnerungen speichern keine Sekundenbruchteile.
        self.dueDate = dueDate.map { Date(timeIntervalSinceReferenceDate: ($0.timeIntervalSinceReferenceDate / 60).rounded() * 60) }
        self.isAllDay = isAllDay
        self.durationMinutes = max(0, durationMinutes)
        self.rule = rule.mode == .fixed ? rule : .once
        self.priority = priority
        self.isCompleted = isCompleted
    }

    /// Derselbe Eintrag dem Inhalt nach: Titel, Termin, Rhythmus und Stand stimmen überein.
    public func isSameEntry(as other: MirrorFields) -> Bool {
        differences(to: other).isDisjoint(with: [.title, .date, .rule, .completion])
    }

    /// Felder, in denen sich `other` unterscheidet.
    public func differences(to other: MirrorFields) -> Set<MirrorField> {
        var result = Set<MirrorField>()
        if title != other.title { result.insert(.title) }
        if notes != other.notes { result.insert(.notes) }
        if location != other.location { result.insert(.location) }
        if link != other.link { result.insert(.link) }
        if dueDate != other.dueDate || (dueDate != nil && isAllDay != other.isAllDay) { result.insert(.date) }
        if durationMinutes != other.durationMinutes { result.insert(.duration) }
        if rule != other.rule { result.insert(.rule) }
        if priority != other.priority { result.insert(.priority) }
        if isCompleted != other.isCompleted { result.insert(.completion) }
        return result
    }
}

public extension MirrorKind {
    /// Felder, die das Gegenstück speichern kann.
    var supportedFields: Set<MirrorField> {
        switch self {
        case .reminder: return [.title, .notes, .link, .date, .rule, .priority, .completion]
        case .event: return [.title, .notes, .location, .link, .date, .duration, .rule, .completion]
        }
    }
}

/// Erledigte Kalendertermine: iOS kennt bei Terminen kein Abhaken, deshalb steht ein Häkchen vor dem Titel.
public enum CalendarCheckmark {
    public static let prefix = "✓ "

    public static func split(_ title: String) -> (title: String, isCompleted: Bool) {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        for mark in ["✓", "✔︎", "✔", "☑︎", "☑", "✅"] where trimmed.hasPrefix(mark) {
            return (trimmed.dropFirst(mark.count).trimmingCharacters(in: .whitespaces), true)
        }
        return (trimmed, false)
    }

    public static func title(_ title: String, isCompleted: Bool) -> String {
        let plain = split(title).title
        return isCompleted ? prefix + plain : plain
    }
}

public struct MirrorLocal: Equatable, Sendable {
    public var itemID: UUID
    /// Verknüpfung zum Gegenstück („ek:…“/„ekr:…“), `nil` = noch keins.
    public var key: String?
    /// Kalender bzw. Erinnerungsliste, in die der Eintrag gehört.
    public var containerID: String
    public var kind: MirrorKind
    public var fields: MirrorFields
    public var modifiedAt: Date

    public init(itemID: UUID, key: String?, containerID: String, kind: MirrorKind, fields: MirrorFields, modifiedAt: Date) {
        self.itemID = itemID
        self.key = key
        self.containerID = containerID
        self.kind = kind
        self.fields = fields
        self.modifiedAt = modifiedAt
    }
}

public struct MirrorRemote: Equatable, Sendable {
    public var key: String
    public var containerID: String
    public var kind: MirrorKind
    public var fields: MirrorFields
    public var modifiedAt: Date?
    /// Serie, deren Rhythmus Restzeit nicht ausdrücken kann („jeden 2. Dienstag“): Termine kommen immer vom Kalender.
    public var isComplexSeries: Bool
    /// Abonnierte und schulische/dienstliche Kalender sind oft schreibgeschützt.
    public var isWritable: Bool

    public init(
        key: String, containerID: String, kind: MirrorKind, fields: MirrorFields, modifiedAt: Date?,
        isComplexSeries: Bool = false, isWritable: Bool = true
    ) {
        self.key = key
        self.containerID = containerID
        self.kind = kind
        self.fields = fields
        self.modifiedAt = modifiedAt
        self.isComplexSeries = isComplexSeries
        self.isWritable = isWritable
    }
}

/// Stand beider Seiten beim letzten Abgleich.
public struct MirrorBase: Codable, Equatable, Sendable {
    public var itemID: UUID
    public var containerID: String
    public var local: MirrorFields
    public var remote: MirrorFields
    public var syncedAt: Date
    /// Kennung des Gegenstücks auf diesem Gerät. Hilft, wenn der Server die gemeinsame Kennung
    /// eines neu angelegten Eintrags nachträglich ändert.
    public var deviceID: String?
    /// Der Eintrag kam von dort. Beim Abschalten des Kalenders kann er aus Restzeit wieder verschwinden.
    public var isImported: Bool
    /// Liste des Eintrags in Restzeit. Nur wenn sie sich seitdem geändert hat, zieht er auch im Kalender um.
    public var listID: UUID?

    public init(
        itemID: UUID, containerID: String, local: MirrorFields, remote: MirrorFields, syncedAt: Date, deviceID: String? = nil,
        isImported: Bool = false, listID: UUID? = nil
    ) {
        self.isImported = isImported
        self.listID = listID
        self.itemID = itemID
        self.containerID = containerID
        self.local = local
        self.remote = remote
        self.syncedAt = syncedAt
        self.deviceID = deviceID
    }
}

/// Merkzettel des Abgleichs. Liegt nur auf dem Gerät, weil jedes iPhone seinen Kalender selbst abgleicht.
public struct MirrorState: Codable, Equatable, Sendable {
    public var bases: [String: MirrorBase]
    /// Termine, die der Nutzer in Restzeit gelöscht, im Kalender aber behalten hat.
    public var ignored: Set<String>
    /// In Restzeit gelöscht und auch im Kalender zu löschen.
    public var deletionRequests: Set<String>
    public var lastSync: Date?

    public init(bases: [String: MirrorBase] = [:], ignored: Set<String> = [], deletionRequests: Set<String> = [], lastSync: Date? = nil) {
        self.bases = bases
        self.ignored = ignored
        self.deletionRequests = deletionRequests
        self.lastSync = lastSync
    }

    public static func decode(_ data: Data) -> MirrorState {
        (try? JSONDecoder().decode(MirrorState.self, from: data)) ?? MirrorState()
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }
}

public enum MirrorAction: Equatable, Sendable {
    /// Neu im Kalender → in Restzeit anlegen.
    case createLocal(key: String)
    /// Beide Seiten gleich → nur die Verknüpfung merken.
    case adopt(itemID: UUID, key: String)
    case updateLocal(itemID: UUID, key: String, fields: Set<MirrorField>)
    /// Auf der anderen Seite abgehakt. Bei Serien ist `nextDue` der neue Termin.
    case completeLocal(itemID: UUID, key: String, nextDue: Date?)
    /// Im Kalender gelöscht → in Restzeit löschen.
    case deleteLocal(itemID: UUID, key: String)
    /// Neu in Restzeit → im Kalender anlegen.
    case createRemote(itemID: UUID)
    case updateRemote(itemID: UUID, key: String, fields: Set<MirrorField>)
    case deleteRemote(key: String)
}

public struct MirrorPlan: Equatable, Sendable {
    public var actions: [MirrorAction]
    /// Auffällig viele Löschungen auf einmal (z. B. weil ein Konto abgemeldet wurde): erst nachfragen.
    public var heldDeletions: [MirrorAction]
    /// Verknüpfte Einträge, die auf einem anderen Gerät aus Restzeit gelöscht wurden: nicht wieder anlegen.
    public var forgotten: Set<String>

    public init(actions: [MirrorAction] = [], heldDeletions: [MirrorAction] = [], forgotten: Set<String> = []) {
        self.actions = actions
        self.heldDeletions = heldDeletions
        self.forgotten = forgotten
    }
}

public enum MirrorPlanner {
    /// - Parameters:
    ///   - remotes: gefundene Termine und Erinnerungen der verknüpften Listen
    ///   - missingKeys: Verknüpfungen, zu denen es nachweislich kein Gegenstück mehr gibt. Einträge außerhalb
    ///     des abgefragten Zeitraums gehören nicht dazu.
    ///   - homes: Kalender und Listen, in denen nur Kopien eigener Einträge stehen („Restzeit“).
    public static func plan(
        locals: [MirrorLocal],
        remotes: [MirrorRemote],
        state: MirrorState,
        missingKeys: Set<String>,
        calendar: Calendar,
        homes: Set<String> = []
    ) -> MirrorPlan {
        var actions: [MirrorAction] = []
        var deletions: [MirrorAction] = []
        var localByKey: [String: MirrorLocal] = [:]
        for local in locals {
            if let key = local.key, localByKey[key] == nil { localByKey[key] = local }
        }
        var seen = Set<String>()
        var vanished: [MirrorRemote] = []
        let twins = twins(locals: locals, remotes: remotes, localByKey: localByKey, state: state, homes: homes)

        for remote in remotes {
            guard seen.insert(remote.key).inserted else { continue }
            if twins.surplus.contains(remote.key) {
                actions.append(.deleteRemote(key: remote.key))
                continue
            }
            if let local = twins.partner[remote.key] {
                actions.append(contentsOf: link(
                    local: local, remote: remote, supported: remote.kind.supportedFields, isHome: homes.contains(remote.containerID)
                ))
                continue
            }
            if state.deletionRequests.contains(remote.key) {
                if remote.isWritable { actions.append(.deleteRemote(key: remote.key)) }
                continue
            }
            guard let local = localByKey[remote.key] else {
                if state.ignored.contains(remote.key) { continue }
                if state.bases[remote.key] != nil {
                    vanished.append(remote)
                } else if !remote.fields.isCompleted {
                    // Erledigtes aus der Vergangenheit nicht nachträglich hereinholen.
                    actions.append(.createLocal(key: remote.key))
                }
                continue
            }
            actions.append(contentsOf: compare(
                local: local, remote: remote, base: state.bases[remote.key], isHome: homes.contains(remote.containerID), calendar: calendar
            ))
        }

        // War verknüpft und fehlt jetzt: auf einem anderen Gerät gelöscht. Fehlt auf einmal sehr viel, hat es einen
        // anderen Grund (z. B. iCloud abgemeldet), dann entsteht alles neu.
        var forgotten = Set<String>()
        if vanished.count >= 5 && vanished.count * 4 > state.bases.count {
            actions += vanished.filter { !$0.fields.isCompleted }.map { .createLocal(key: $0.key) }
        } else {
            forgotten = Set(vanished.map(\.key))
        }

        let paired = Set(twins.partner.values.map(\.itemID))
        for local in locals where !paired.contains(local.itemID) {
            if let key = local.key {
                guard !seen.contains(key), missingKeys.contains(key), state.bases[key] != nil else { continue }
                // Erledigtes bleibt als Verlauf erhalten, auch wenn die Erinnerung aufgeräumt wurde.
                if !local.fields.isCompleted { deletions.append(.deleteLocal(itemID: local.itemID, key: key)) }
            } else if !local.containerID.isEmpty, !local.fields.isCompleted {
                actions.append(.createRemote(itemID: local.itemID))
            }
        }

        let linkedCount = locals.filter { $0.key != nil }.count
        if deletions.count >= 5 && deletions.count * 4 > linkedCount {
            return MirrorPlan(actions: actions, heldDeletions: deletions, forgotten: forgotten)
        }
        return MirrorPlan(actions: actions + deletions, forgotten: forgotten)
    }

    /// Findet Gegenstücke, die zusammengehören, ohne verknüpft zu sein, und doppelte eigene Kopien.
    ///
    /// Wer denselben Termin schon in Restzeit und im Kalender stehen hat, bekommt ihn beim Verbinden nicht zweimal.
    /// In den eigenen Kalendern (`homes`) legen außerdem manchmal zwei Geräte denselben Eintrag gleichzeitig an, oder
    /// die App wurde neu installiert. Bei Doppeln bleibt überall dieselbe Kopie stehen: die mit der kleineren Kennung.
    /// In fremden Kalendern wird nie etwas als doppelt gelöscht.
    private static func twins(
        locals: [MirrorLocal], remotes: [MirrorRemote], localByKey: [String: MirrorLocal], state: MirrorState, homes: Set<String>
    ) -> (partner: [String: MirrorLocal], surplus: Set<String>) {
        guard !homes.isEmpty || locals.contains(where: { $0.key == nil }) else { return ([:], []) }
        let existing = Dictionary(remotes.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        var partner: [String: MirrorLocal] = [:]
        var surplus = Set<String>()
        var used = Set<UUID>()
        // Fremde Kalender zuerst: Steht der Termin dort, braucht er keine Kopie in „Restzeit“.
        let ordered = remotes.sorted { (homes.contains($0.containerID) ? 1 : 0, $0.key) < (homes.contains($1.containerID) ? 1 : 0, $1.key) }
        for remote in ordered {
            let isHome = homes.contains(remote.containerID)
            guard localByKey[remote.key] == nil, partner[remote.key] == nil,
                  isHome ? remote.isWritable : state.bases[remote.key] == nil && !remote.fields.isCompleted,
                  !state.ignored.contains(remote.key), !state.deletionRequests.contains(remote.key) else { continue }
            let same = locals.filter { local in
                guard local.kind == remote.kind, !used.contains(local.itemID), isHome || local.key == nil,
                      homes.contains(local.containerID) || (!isHome && local.containerID == remote.containerID) else { return false }
                return local.fields.isSameEntry(as: remote.fields)
            }
            // Zuerst Einträge ohne Kopie, dann solche, deren Kopie verschwunden ist, zuletzt echte Doppel.
            if let free = same.first(where: { $0.key == nil }) ?? same.first(where: { existing[$0.key ?? ""] == nil }) {
                partner[remote.key] = free
                used.insert(free.itemID)
            } else if let double = same.first, let key = double.key, existing[key]?.isWritable == true {
                if key < remote.key {
                    surplus.insert(remote.key)
                } else {
                    partner[remote.key] = double
                    used.insert(double.itemID)
                    surplus.insert(key)
                }
            }
        }
        return (partner, surplus)
    }

    static func compare(local: MirrorLocal, remote: MirrorRemote, base: MirrorBase?, isHome: Bool, calendar: Calendar) -> [MirrorAction] {
        let supported = remote.kind.supportedFields
        guard let base else { return link(local: local, remote: remote, supported: supported, isHome: isHome) }

        let remoteChanges = base.remote.differences(to: remote.fields).intersection(supported)
        var localChanges = base.local.differences(to: local.fields).intersection(supported)
        if remote.isComplexSeries { localChanges.subtract([.date, .duration, .rule]) }
        // Ein Kalendertermin braucht ein Datum: Wurde es in Restzeit entfernt, gilt das des Kalenders.
        let lostDate = remote.kind == .event && local.fields.dueDate == nil && remote.fields.dueDate != nil

        // Auf der anderen Seite abgehakt?
        if remoteChanges.contains(.completion), remote.fields.isCompleted, !local.fields.isCompleted {
            return [.completeLocal(itemID: local.itemID, key: remote.key, nextDue: nil)]
        }
        // Nur Erinnerungen springen beim Abhaken weiter; Kalenderserien laufen von selbst.
        if remote.kind == .reminder, remoteChanges.contains(.date), !localChanges.contains(.date), !local.fields.isCompleted,
           let next = advancedSeries(from: base.remote, to: remote.fields, calendar: calendar) {
            return [.completeLocal(itemID: local.itemID, key: remote.key, nextDue: next)]
        }

        var pull = Set<MirrorField>()
        var push = Set<MirrorField>()
        let remoteIsNewer = (remote.modifiedAt ?? .distantPast) >= local.modifiedAt
        for field in remoteChanges.union(localChanges) {
            switch (remoteChanges.contains(field), localChanges.contains(field)) {
            case (true, true): if remoteIsNewer { pull.insert(field) } else { push.insert(field) }
            case (true, false): pull.insert(field)
            case (false, true): push.insert(field)
            case (false, false): break
            }
        }
        if lostDate {
            push.remove(.date)
            pull.insert(.date)
        }
        // Gleich gewordene Felder brauchen keine Aktion, der neue Stand muss aber gemerkt werden.
        let stillDifferent = local.fields.differences(to: remote.fields)
        let settled = pull.union(push).subtracting(stillDifferent)
        pull.formIntersection(stillDifferent)
        push.formIntersection(stillDifferent)

        if !remote.isWritable && !push.isEmpty {
            // Schreibgeschützt: Restzeit übernimmt den Stand des Kalenders zurück.
            pull.formUnion(push)
            push = []
        }
        var actions: [MirrorAction] = []
        if !pull.isEmpty { actions.append(.updateLocal(itemID: local.itemID, key: remote.key, fields: pull)) }
        if !push.isEmpty { actions.append(.updateRemote(itemID: local.itemID, key: remote.key, fields: push)) }
        if actions.isEmpty && !settled.isEmpty { actions.append(.adopt(itemID: local.itemID, key: remote.key)) }
        return actions
    }

    /// Erste Verknüpfung (z. B. ein früher importierter Termin): die jüngere Fassung gilt.
    ///
    /// Notizen, Ort und Ähnliches gehen dabei nicht verloren. Was nur im Kalender steht, kommt nach Restzeit. Umgekehrt
    /// nur bei eigenen Kopien: Eine Notiz in Restzeit kann privat sein, der fremde Kalender geteilt. Dorthin kommt sie
    /// erst, wenn sie nach dem Verbinden geändert wird.
    private static func link(local: MirrorLocal, remote: MirrorRemote, supported: Set<MirrorField>, isHome: Bool) -> [MirrorAction] {
        let different = local.fields.differences(to: remote.fields).intersection(supported)
        if different.contains(.completion), remote.fields.isCompleted {
            return [.completeLocal(itemID: local.itemID, key: remote.key, nextDue: nil)]
        }
        let remoteIsNewer = (remote.modifiedAt ?? .distantPast) >= local.modifiedAt
        var pull = Set<MirrorField>()
        var push = Set<MirrorField>()
        for field in different {
            switch (local.fields.isBlank(field), remote.fields.isBlank(field)) {
            case (true, false): pull.insert(field)
            case (false, true) where isHome: push.insert(field)
            case (false, _) where !isHome && MirrorField.details.contains(field): break
            default: if remoteIsNewer || !remote.isWritable { pull.insert(field) } else { push.insert(field) }
            }
        }
        if remote.isComplexSeries { push.subtract([.date, .duration, .rule]) }
        // Schreibgeschützt: Was nur in Restzeit steht, bleibt hier stehen.
        if !remote.isWritable { push = [] }
        var actions: [MirrorAction] = []
        if !pull.isEmpty { actions.append(.updateLocal(itemID: local.itemID, key: remote.key, fields: pull)) }
        if !push.isEmpty { actions.append(.updateRemote(itemID: local.itemID, key: remote.key, fields: push)) }
        return actions.isEmpty ? [.adopt(itemID: local.itemID, key: remote.key)] : actions
    }

    /// Liegen beide Termine auf derselben Serie? Dann ist ein späterer Termin nur das nächste Vorkommen.
    public static func isSameSeries(_ first: Date, _ second: Date, rule: RepeatRule, calendar: Calendar) -> Bool {
        guard rule.mode == .fixed else { return first == second }
        let days = abs(calendar.dayDistance(from: first, to: second))
        let a = calendar.dateComponents([.year, .month, .day], from: first)
        let b = calendar.dateComponents([.year, .month, .day], from: second)
        let months = abs(((a.year ?? 0) - (b.year ?? 0)) * 12 + (a.month ?? 0) - (b.month ?? 0))
        switch rule.unit {
        case .day: return days % rule.interval == 0
        case .week: return days % (7 * rule.interval) == 0
        case .month: return a.day == b.day && months % rule.interval == 0
        case .year: return a.day == b.day && a.month == b.month && months % (12 * rule.interval) == 0
        }
    }

    /// Eine abgehakte Serie erkennt man in den Erinnerungen daran, dass sie auf den nächsten Termin gesprungen ist.
    static func advancedSeries(from old: MirrorFields, to new: MirrorFields, calendar: Calendar) -> Date? {
        guard new.rule.isRepeating, old.rule == new.rule, !new.isCompleted,
              let before = old.dueDate, let after = new.dueDate, after > before else { return nil }
        let expected = Recurrence.firstOccurrence(after: before, anchor: before, rule: new.rule, calendar: calendar)
        return calendar.isDate(expected, inSameDayAs: after) ? after : nil
    }
}

private extension MirrorFields {
    /// Hier steht nichts. Titel, Termin, Rhythmus und Stand zählen nicht dazu: Dort ist auch „nichts“ eine Angabe.
    func isBlank(_ field: MirrorField) -> Bool {
        switch field {
        case .notes: return notes.isEmpty
        case .location: return location.isEmpty
        case .link: return link.isEmpty
        case .duration: return durationMinutes == 0
        case .priority: return priority == .none
        case .title, .date, .rule, .completion: return false
        }
    }
}

public extension MirrorFields {
    /// Übernimmt ein einzelnes Feld.
    mutating func copy(_ field: MirrorField, from other: MirrorFields) {
        switch field {
        case .title: title = other.title
        case .notes: notes = other.notes
        case .location: location = other.location
        case .link: link = other.link
        case .date:
            dueDate = other.dueDate
            isAllDay = other.isAllDay
        case .duration: durationMinutes = other.durationMinutes
        case .rule: rule = other.rule
        case .priority: priority = other.priority
        case .completion: isCompleted = other.isCompleted
        }
    }
}
