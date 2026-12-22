import EventKit
import Foundation
import Observation
import RestzeitCore
import SwiftData

/// Was mit einem Kalender oder einer Erinnerungsliste passieren soll.
enum MirrorMode: String, Codable, Sendable {
    /// Nur im Kalender der App anzeigen, keine Einträge anlegen.
    case show
    /// In beide Richtungen abgleichen.
    case mirror
}

/// Verbindung zwischen einem Kalender (bzw. einer Erinnerungsliste) und einer Liste in Restzeit.
/// Gilt nur für dieses Gerät, weil iOS die Kalender auf jedem Gerät anders nummeriert.
struct MirrorLink: Codable, Equatable, Identifiable, Sendable {
    var containerID: String
    var kind: MirrorKind
    var mode: MirrorMode
    var title: String
    var categoryID: UUID?

    var id: String { containerID }
}

/// Gleicht Einträge mit Kalender und Erinnerungen ab – in beide Richtungen.
///
/// Entscheidungen trifft `MirrorPlanner` (getestet), hier wird gelesen und geschrieben. iOS weckt Apps bei
/// Kalenderänderungen nicht auf: Der Abgleich läuft beim Öffnen, bei Änderungen während die App offen ist
/// und gelegentlich im Hintergrund.
@MainActor
@Observable
final class MirrorService {
    static let shared = MirrorService()

    private(set) var links: [MirrorLink]
    private(set) var isSyncing = false
    private(set) var lastSync: Date?
    private(set) var lastError: String?
    /// Auffällig viele Löschungen auf einmal: erst nachfragen.
    private(set) var heldDeletions = 0
    /// Bindung für die Rückfrage; geschlossen wird sie nur durch eine Antwort.
    var asksAboutDeletions: Bool {
        get { heldDeletions > 0 }
        set {}
    }

    /// Eigene Schreibvorgänge lösen ebenfalls Änderungsmeldungen aus; die sollen keinen neuen Lauf starten.
    @ObservationIgnored private(set) var isWriting = false
    @ObservationIgnored private var needsAnotherRun = false
    @ObservationIgnored private var state: MirrorState
    @ObservationIgnored private var allowsMassDeletion = false
    @ObservationIgnored private var access: CalendarImportService { .shared }

    private static var stateURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("mirror-state.json")
    }

    private init() {
        links = (AppSettings.defaults.data(forKey: SettingsKey.mirrorLinks))
            .flatMap { try? JSONDecoder().decode([MirrorLink].self, from: $0) } ?? []
        state = links.isEmpty ? MirrorState() : ((try? Data(contentsOf: Self.stateURL)).map(MirrorState.decode) ?? MirrorState())
        lastSync = state.lastSync
    }

    /// Mindestens ein Kalender wird abgeglichen.
    var isConfigured: Bool { links.contains { $0.mode == .mirror } }

    var shownCalendarIDs: Set<String> { Set(links.filter { $0.mode == .show }.map(\.containerID)) }

    func link(for containerID: String) -> MirrorLink? { links.first { $0.containerID == containerID } }

    func link(forCategory id: UUID?) -> MirrorLink? {
        guard let id else { return nil }
        return links.first { $0.mode == .mirror && $0.categoryID == id }
    }

    // MARK: Einrichten

    /// Schaltet einen Kalender bzw. eine Liste ein, um oder aus.
    func setMode(_ mode: MirrorMode?, for info: CalendarImportService.CalendarInfo, kind: MirrorKind, context: ModelContext) {
        let previous = link(for: info.id)
        guard previous?.mode != mode else { return }
        links.removeAll { $0.containerID == info.id }
        if let mode {
            var link = MirrorLink(containerID: info.id, kind: kind, mode: mode, title: info.title, categoryID: previous?.categoryID)
            if mode == .mirror {
                link.categoryID = category(for: info, preferred: previous?.categoryID, context: context).id
            }
            links.append(link)
        }
        if previous?.mode == .mirror && mode != .mirror {
            state.bases = state.bases.filter { $0.value.containerID != info.id }
        }
        persist()
        DataCoordinator.shared.dataChanged()
    }

    /// Verbindet eine vorhandene Liste mit einem Kalender (`nil` = trennen).
    func connect(_ category: ItemCategory, to info: CalendarImportService.CalendarInfo?, kind: MirrorKind) {
        for index in links.indices where links[index].categoryID == category.id { links[index].categoryID = nil }
        links.removeAll { $0.mode == .mirror && $0.categoryID == nil }
        if let info {
            links.removeAll { $0.containerID == info.id }
            links.append(MirrorLink(containerID: info.id, kind: kind, mode: .mirror, title: info.title, categoryID: category.id))
        }
        let active = Set(links.filter { $0.mode == .mirror }.map(\.containerID))
        state.bases = state.bases.filter { active.contains($0.value.containerID) }
        persist()
        DataCoordinator.shared.dataChanged()
    }

    /// Legt in der Erinnerungen-App eine Liste mit dem Namen der Restzeit-Liste an.
    func createReminderList(for category: ItemCategory) throws {
        let store = access.store
        let list = EKCalendar(for: .reminder, eventStore: store)
        list.title = category.name
        list.cgColor = UIColorBridge.cgColor(hex: category.colorHex)
        guard let source = store.defaultCalendarForNewReminders()?.source
                ?? store.sources.first(where: { $0.sourceType == .calDAV || $0.sourceType == .local }) else {
            throw MirrorError.noAccount
        }
        list.source = source
        isWriting = true
        defer { finishWriting() }
        try store.saveCalendar(list, commit: true)
        connect(category, to: .init(id: list.calendarIdentifier, title: list.title, sourceTitle: source.title, colorHex: category.colorHex), kind: .reminder)
    }

    private func category(for info: CalendarImportService.CalendarInfo, preferred: UUID?, context: ModelContext) -> ItemCategory {
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        if let match = categories.first(where: { $0.id == preferred }) { return match }
        let taken = Set(links.compactMap(\.categoryID))
        if let sameName = categories.first(where: { $0.name.caseInsensitiveCompare(info.title) == .orderedSame && !taken.contains($0.id) }) {
            return sameName
        }
        let created = ItemCategory(
            name: info.title,
            colorHex: info.colorHex ?? ColorPalette.brandHex,
            symbolName: SymbolGuesser.symbol(for: info.title, kind: .event),
            sortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1,
            spaceRaw: AppSettings.workspace == .work ? Workspace.work.rawValue : ""
        )
        context.insert(created)
        ItemActions.save(context)
        return created
    }

    /// Trennt alle Verbindungen (vor „Alle Daten löschen“). Kalender und Erinnerungen bleiben, wie sie sind.
    func disconnectAll() {
        links = []
        state = MirrorState()
        heldDeletions = 0
        persist()
    }

    /// Nach „Ersetzen“ durch eine Sicherung: alles neu verknüpfen, damit nichts als gelöscht gilt.
    func relink(context: ModelContext) {
        guard isConfigured else { return }
        state.bases = [:]
        let existing = Set(((try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []).map(\.id))
        for index in links.indices where links[index].mode == .mirror {
            if let id = links[index].categoryID, existing.contains(id) { continue }
            let info = CalendarImportService.CalendarInfo(id: links[index].containerID, title: links[index].title, sourceTitle: "", colorHex: nil)
            links[index].categoryID = category(for: info, preferred: nil, context: context).id
        }
        persist()
    }

    // MARK: Meldungen aus der App

    func entryDeleted(key: String, alsoRemote: Bool) {
        guard state.bases[key] != nil || isConfigured else { return }
        state.bases[key] = nil
        if alsoRemote { state.deletionRequests.insert(key) } else { state.ignored.insert(key) }
        persistState()
    }

    func entryRestored(key: String) {
        guard state.ignored.contains(key) || state.deletionRequests.contains(key) else { return }
        state.ignored.remove(key)
        state.deletionRequests.remove(key)
        persistState()
    }

    func categoryMerged(from old: UUID, into new: UUID) {
        guard let index = links.firstIndex(where: { $0.categoryID == old }) else { return }
        links[index].categoryID = new
        persist()
    }

    /// Antwort auf die Rückfrage bei vielen Löschungen.
    func resolveHeldDeletions(delete: Bool, context: ModelContext) async {
        heldDeletions = 0
        if delete {
            allowsMassDeletion = true
        } else {
            // Behalten: Die Einträge bleiben in Restzeit, die Verknüpfung entfällt.
            let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
            for item in items {
                if let key = item.sourceIdentifier, heldKeys.contains(key) {
                    item.sourceIdentifier = nil
                    state.bases[key] = nil
                }
            }
            heldKeys = []
            persistState()
            ItemActions.save(context)
        }
        await sync(context: context)
        allowsMassDeletion = false
    }

    @ObservationIgnored private var heldKeys: Set<String> = []

    // MARK: Abgleich

    func sync(context: ModelContext) async {
        // Mit dem leeren Notfall-Speicher (Datenbank nicht lesbar) sähe alles wie gelöscht aus.
        guard isConfigured, DataStack.startupError == nil else { return }
        guard !isSyncing else {
            needsAnotherRun = true
            return
        }
        access.refreshStatus()
        let active = links.filter { link in
            guard link.mode == .mirror else { return false }
            return link.kind == .reminder ? access.hasReminderAccess : access.hasEventAccess
        }
        guard !active.isEmpty else {
            lastError = L("Restzeit hat keinen Zugriff auf Kalender oder Erinnerungen.", "Restzeit has no access to Calendar or Reminders.")
            return
        }
        isSyncing = true
        defer { isSyncing = false }

        repeat {
            needsAnotherRun = false
            await run(active, context: context)
        } while needsAnotherRun
    }

    private func run(_ active: [MirrorLink], context: ModelContext) async {
        let store = access.store
        // Fehlt ein ganzer Kalender (Konto abgemeldet), bleibt in Restzeit alles stehen.
        let available = Set((store.calendars(for: .event) + store.calendars(for: .reminder)).map(\.calendarIdentifier))
        let usable = active.filter { available.contains($0.containerID) }
        let lost = active.filter { !available.contains($0.containerID) }
        lastError = lost.isEmpty ? nil : L(
            "Nicht gefunden: \(AppText.joinList(lost.map(\.title))). Prüfe, ob das Konto in iOS noch eingerichtet ist.",
            "Not found: \(AppText.joinList(lost.map(\.title))). Check whether the account is still set up in iOS."
        )
        guard !usable.isEmpty else { return }

        let now = Date.now
        let calendar = AppFormat.calendar
        let usableIDs = Set(usable.map(\.containerID))
        let request = MirrorReader.Request(
            reminderLists: usable.filter { $0.kind == .reminder }.map(\.containerID),
            calendars: usable.filter { $0.kind == .event }.map(\.containerID),
            days: max(7, AppSettings.defaults.integer(forKey: SettingsKey.mirrorDays)),
            known: state.bases.filter { usableIDs.contains($0.value.containerID) }.mapValues(\.deviceID),
            now: now,
            calendar: calendar
        )
        let box = MirrorReader.StoreBox(store: store)
        let read = await Task.detached(priority: .utility) { await MirrorReader.read(request, box: box) }.value

        var items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        rename(read.renamed, items: items)
        var remotes = Dictionary(read.items.map { ($0.remote.key, $0) }, uniquingKeysWith: { first, _ in first })
        let cleaned = cleanUpPastEvents(&items, remotes: remotes, now: now, calendar: calendar, context: context)
        for key in cleaned { remotes[key] = nil }
        detachOldImports(items, usable: usable, remotes: remotes)
        let locals = items.compactMap { local(for: $0, usable: usable, remotes: remotes, now: now, calendar: calendar) }
        let itemByID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let localByKey = Dictionary(locals.compactMap { entry in entry.key.map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })

        let plan = MirrorPlanner.plan(
            locals: locals,
            remotes: read.items.filter { remotes[$0.remote.key] != nil }.map { adjusted($0.remote, local: localByKey[$0.remote.key], item: localByKey[$0.remote.key].flatMap { itemByID[$0.itemID] }, calendar: calendar) },
            state: state,
            missingKeys: read.missing,
            calendar: calendar
        )

        for key in plan.forgotten {
            state.bases[key] = nil
            state.ignored.insert(key)
        }

        var actions = plan.actions
        if !plan.heldDeletions.isEmpty {
            if allowsMassDeletion {
                actions += plan.heldDeletions
                heldKeys = []
            } else {
                heldKeys = Set(plan.heldDeletions.compactMap { action in
                    if case .deleteLocal(_, let key) = action { return key }
                    return nil
                })
                heldDeletions = heldKeys.count
            }
        }

        var changedLocally = !cleaned.isEmpty
        isWriting = true
        for action in actions {
            changedLocally = apply(action, items: itemByID, remotes: remotes, links: usable, now: now, calendar: calendar, context: context) || changedLocally
        }
        finishWriting()

        state.lastSync = now
        lastSync = now
        persistState()
        if changedLocally { ItemActions.save(context) }
    }

    /// Eigene Änderungen melden sich zeitversetzt zurück.
    private func finishWriting() {
        Task {
            try? await Task.sleep(for: .seconds(2))
            isWriting = false
        }
    }

    private func rename(_ renamed: [String: String], items: [CountdownItem]) {
        for (old, new) in renamed {
            state.bases[new] = state.bases.removeValue(forKey: old)
            for item in items where item.sourceIdentifier == old { item.sourceIdentifier = new }
        }
    }

    /// Abgelaufene Kalendertermine verschwinden am Folgetag aus Restzeit; im Kalender bleiben sie.
    private func cleanUpPastEvents(
        _ items: inout [CountdownItem], remotes: [String: MirrorReader.Item], now: Date, calendar: Calendar, context: ModelContext
    ) -> Set<String> {
        let today = calendar.startOfDay(for: now)
        func isOver(_ start: Date, minutes: Int) -> Bool { start.addingTimeInterval(TimeInterval(minutes * 60)) < today }
        var removed = Set<String>()
        items.removeAll { item in
            guard item.kind == .event, !item.isPinned, let key = item.sourceIdentifier, MirrorKey.kind(of: key) == .event,
                  state.bases[key] != nil else { return false }
            let isDone = item.isCompleted || item.schedule.state(now: now, calendar: calendar) == .past
            guard isDone, isOver(item.dueDate, minutes: item.durationMinutes) else { return false }
            // Serien, deren nächster Termin noch kommt, bleiben und erhalten gleich das neue Datum.
            if let next = remotes[key]?.remote.fields, let due = next.dueDate, !isOver(due, minutes: next.durationMinutes) { return false }
            state.bases[key] = nil
            removed.insert(key)
            context.delete(item)
            return true
        }
        return removed
    }

    /// Früher einmalig importierte Einträge tragen eine Kennung, sind aber nicht verknüpft. Liegt ihre Liste jetzt in
    /// einem Abgleich und gibt es das Original nicht mehr (oder nur in der jeweils anderen App), zählen sie als neu.
    private func detachOldImports(_ items: [CountdownItem], usable: [MirrorLink], remotes: [String: MirrorReader.Item]) {
        for item in items {
            guard let key = item.sourceIdentifier, let kind = MirrorKey.kind(of: key), state.bases[key] == nil, remotes[key] == nil,
                  let link = usable.first(where: { $0.categoryID != nil && $0.categoryID == item.category?.id }) else { continue }
            if link.kind != kind || access.store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key)).isEmpty {
                item.sourceIdentifier = nil
            }
        }
    }

    // MARK: Übersetzen

    private func local(
        for item: CountdownItem, usable: [MirrorLink], remotes: [String: MirrorReader.Item], now: Date, calendar: Calendar
    ) -> MirrorLocal? {
        let key = MirrorKey.kind(of: item.sourceIdentifier) == nil ? nil : item.sourceIdentifier
        let fields = fields(of: item, now: now, calendar: calendar)
        if let key {
            // Verknüpft oder früher importiert und jetzt im abgeglichenen Kalender wiedergefunden.
            guard let kind = MirrorKey.kind(of: key), state.bases[key] != nil || remotes[key] != nil else { return nil }
            let container = state.bases[key]?.containerID ?? remotes[key]?.remote.containerID ?? ""
            return MirrorLocal(itemID: item.id, key: key, containerID: container, kind: kind, fields: fields, modifiedAt: item.updatedAt)
        }
        guard let link = usable.first(where: { $0.categoryID != nil && $0.categoryID == item.category?.id }),
              (item.sourceIdentifier ?? "").hasPrefix(SampleData.sourcePrefix) == false else { return nil }
        if link.kind == .event {
            // Kalendertermine brauchen ein Datum, und Vergangenes wird nicht nachgetragen.
            guard item.hasDueDate, item.schedule.state(now: now, calendar: calendar) != .past else { return nil }
        }
        return MirrorLocal(itemID: item.id, key: nil, containerID: link.containerID, kind: link.kind, fields: fields, modifiedAt: item.updatedAt)
    }

    private func fields(of item: CountdownItem, now: Date, calendar: Calendar) -> MirrorFields {
        let schedule = item.schedule
        return MirrorFields(
            title: item.title,
            notes: item.notes,
            location: item.location,
            link: item.link,
            dueDate: schedule.hasDueDate ? schedule.effectiveDueDate(now: now, calendar: calendar) : nil,
            isAllDay: schedule.isAllDay,
            durationMinutes: item.durationMinutes,
            rule: schedule.rule,
            priority: item.priority,
            isCompleted: schedule.isCompleted
        )
    }

    /// Eine Kalenderserie läuft von selbst weiter. Eine überfällige Aufgabe soll deshalb nicht springen.
    private func adjusted(_ remote: MirrorRemote, local: MirrorLocal?, item: CountdownItem?, calendar: Calendar) -> MirrorRemote {
        guard remote.kind == .event, remote.fields.rule.isRepeating, let local, item?.kind == .task,
              local.fields.rule == remote.fields.rule, let mine = local.fields.dueDate, let theirs = remote.fields.dueDate,
              mine < theirs, MirrorPlanner.isSameSeries(mine, theirs, rule: remote.fields.rule, calendar: calendar) else { return remote }
        var copy = remote
        copy.fields.dueDate = mine
        return copy
    }

    // MARK: Ausführen

    /// Liefert `true`, wenn sich an den Einträgen etwas geändert hat.
    private func apply(
        _ action: MirrorAction, items: [UUID: CountdownItem], remotes: [String: MirrorReader.Item],
        links: [MirrorLink], now: Date, calendar: Calendar, context: ModelContext
    ) -> Bool {
        switch action {
        case .createLocal(let key):
            guard let found = remotes[key] else { return false }
            let link = links.first { $0.containerID == found.remote.containerID }
            let item = makeItem(from: found.remote, link: link, context: context, calendar: calendar)
            remember(item, found: found, now: now, calendar: calendar)
            return true

        case .adopt(let id, let key):
            guard let item = items[id], let found = remotes[key] else { return false }
            remember(item, found: found, now: now, calendar: calendar)
            return false

        case .updateLocal(let id, let key, let fields):
            guard let item = items[id], let found = remotes[key] else { return false }
            write(found.remote, fields: fields, to: item, calendar: calendar)
            item.touch()
            remember(item, found: found, now: now, calendar: calendar)
            return true

        case .completeLocal(let id, let key, let nextDue):
            guard let item = items[id], let found = remotes[key] else { return false }
            let date = found.completedAt ?? now
            if item.kind == .task {
                ItemActions.complete(item, at: date, in: context)
                if let nextDue { item.schedule = item.schedule.postponed(to: nextDue, calendar: calendar) }
            } else {
                item.isCompleted = true
                item.completedAt = date
                item.touch()
            }
            remember(item, found: found, now: now, calendar: calendar)
            if nextDue == nil && !item.isCompleted {
                // „3 Monate nach Erledigung“: Die Erinnerung öffnet sich mit dem neuen Termin wieder.
                updateRemote(item, key: key, fields: [.completion, .date], now: now, calendar: calendar)
            }
            return true

        case .deleteLocal(let id, let key):
            guard let item = items[id] else { return false }
            state.bases[key] = nil
            context.delete(item)
            return true

        case .createRemote(let id):
            guard let item = items[id], let link = links.first(where: { $0.categoryID == item.category?.id }) else { return false }
            return createRemote(item, link: link, now: now, calendar: calendar)

        case .updateRemote(let id, let key, let fields):
            guard let item = items[id] else { return false }
            updateRemote(item, key: key, fields: fields, now: now, calendar: calendar)
            return false

        case .deleteRemote(let key):
            deleteRemote(key)
            return false
        }
    }

    private func remember(_ item: CountdownItem, found: MirrorReader.Item, now: Date, calendar: Calendar) {
        item.sourceIdentifier = found.remote.key
        item.isComplexSeries = found.remote.isComplexSeries
        state.ignored.remove(found.remote.key)
        state.bases[found.remote.key] = MirrorBase(
            itemID: item.id, containerID: found.remote.containerID,
            local: fields(of: item, now: now, calendar: calendar), remote: found.remote.fields,
            syncedAt: now, deviceID: found.deviceID
        )
    }

    private func makeItem(from remote: MirrorRemote, link: MirrorLink?, context: ModelContext, calendar: Calendar) -> CountdownItem {
        let fields = remote.fields
        let kind: ItemKind = remote.kind == .reminder ? .task : .event
        let schedule = fields.dueDate.map {
            ItemSchedule(kind: kind, dueDate: $0, isAllDay: fields.isAllDay, rule: fields.rule, createdAt: .now)
        } ?? .unscheduled(kind: kind)
        let wantsReminders = AppSettings.defaults.bool(forKey: SettingsKey.mirrorReminders) && fields.dueDate != nil
        let item = CountdownItem(
            title: fields.title,
            schedule: schedule,
            notes: fields.notes,
            symbolName: SymbolGuesser.symbol(for: fields.title, kind: kind),
            // Kalender und Erinnerungen melden sich selbst; doppelte Hinweise gibt es nur auf Wunsch.
            reminderOffsets: wantsReminders ? AppSettings.defaultOffsets(isAllDay: fields.isAllDay) : []
        )
        item.location = fields.location
        item.link = fields.link
        item.priorityRaw = fields.priority.rawValue
        item.durationMinutes = fields.durationMinutes
        item.sourceName = link?.title
        context.insert(item)
        if let id = link?.categoryID {
            item.category = try? context.fetch(FetchDescriptor<ItemCategory>(predicate: #Predicate { $0.id == id })).first
        }
        return item
    }

    private func write(_ remote: MirrorRemote, fields: Set<MirrorField>, to item: CountdownItem, calendar: Calendar) {
        let source = remote.fields
        if fields.contains(.title) { item.title = source.title }
        if fields.contains(.notes) { item.notes = source.notes }
        if fields.contains(.location) { item.location = source.location }
        if fields.contains(.link) { item.link = source.link }
        if fields.contains(.priority) { item.priorityRaw = source.priority.rawValue }
        if fields.contains(.duration) { item.durationMinutes = source.durationMinutes }
        // „Nach Erledigung“ kennt der Kalender nicht; ein fehlender Rhythmus dort ändert daran nichts.
        if fields.contains(.rule) && !(item.rule.mode == .afterCompletion && source.rule == .once) { item.rule = source.rule }
        if fields.contains(.date) {
            if let due = source.dueDate {
                item.hasDueDate = true
                item.isAllDay = source.isAllDay
                item.dueDate = due
                item.anchorDate = due
            } else {
                item.schedule = ItemSchedule(
                    kind: item.kind, dueDate: item.dueDate, isCompleted: item.isCompleted, completedAt: item.completedAt,
                    lastCompletedAt: item.lastCompletedAt, createdAt: item.createdAt, hasDueDate: false
                )
            }
        }
        if fields.contains(.completion) && !source.isCompleted { item.schedule = item.schedule.reopened() }
    }

    // MARK: Schreiben in Kalender und Erinnerungen

    private func createRemote(_ item: CountdownItem, link: MirrorLink, now: Date, calendar: Calendar) -> Bool {
        let store = access.store
        guard let container = store.calendar(withIdentifier: link.containerID), container.allowsContentModifications else { return false }
        let values = fields(of: item, now: now, calendar: calendar)
        do {
            let created: EKCalendarItem
            switch link.kind {
            case .reminder:
                let reminder = EKReminder(eventStore: store)
                reminder.calendar = container
                fill(reminder, with: values, fields: Set(MirrorField.allCases), calendar: calendar)
                try store.save(reminder, commit: true)
                created = reminder
            case .event:
                let event = EKEvent(eventStore: store)
                event.calendar = container
                fill(event, with: values, fields: Set(MirrorField.allCases), calendar: calendar)
                try store.save(event, span: .futureEvents, commit: true)
                created = event
            }
            let key = MirrorKey.make(link.kind, externalID: created.calendarItemExternalIdentifier ?? created.calendarItemIdentifier)
            item.sourceIdentifier = key
            item.sourceName = link.title
            state.bases[key] = MirrorBase(
                itemID: item.id, containerID: link.containerID, local: values, remote: expected(values, kind: link.kind),
                syncedAt: now, deviceID: created.calendarItemIdentifier
            )
            return true
        } catch {
            report(error)
            return false
        }
    }

    private func updateRemote(_ item: CountdownItem, key: String, fields changed: Set<MirrorField>, now: Date, calendar: Calendar) {
        let store = access.store
        guard let kind = MirrorKey.kind(of: key), let base = state.bases[key] else { return }
        let values = fields(of: item, now: now, calendar: calendar)
        do {
            switch kind {
            case .reminder:
                guard let reminder = reminder(for: key, base: base) else { return }
                fill(reminder, with: values, fields: changed, calendar: calendar)
                try store.save(reminder, commit: true)
            case .event:
                guard let event = event(for: key, base: base, calendar: calendar) else { return }
                fill(event, with: values, fields: changed, calendar: calendar)
                try store.save(event, span: event.hasRecurrenceRules ? .futureEvents : .thisEvent, commit: true)
            }
            var remote = base.remote
            let target = expected(values, kind: kind)
            for field in changed { remote.copy(field, from: target) }
            state.bases[key] = MirrorBase(
                itemID: item.id, containerID: base.containerID, local: values, remote: remote, syncedAt: now, deviceID: base.deviceID
            )
        } catch {
            store.reset()
            report(error)
        }
    }

    private func deleteRemote(_ key: String) {
        let store = access.store
        let matches = store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key))
        do {
            for item in matches {
                if let reminder = item as? EKReminder { try store.remove(reminder, commit: true) }
                if let event = item as? EKEvent { try store.remove(event, span: .futureEvents, commit: true) }
            }
            state.deletionRequests.remove(key)
        } catch {
            report(error)
        }
    }

    private func reminder(for key: String, base: MirrorBase) -> EKReminder? {
        access.store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key)).lazy.compactMap { $0 as? EKReminder }.first
            ?? base.deviceID.flatMap { access.store.calendarItem(withIdentifier: $0) as? EKReminder }
    }

    /// Bei Serien das Vorkommen, das beim letzten Abgleich galt – Änderungen wirken ab dort.
    private func event(for key: String, base: MirrorBase, calendar: Calendar) -> EKEvent? {
        let store = access.store
        let externalID = MirrorKey.externalID(of: key)
        if base.remote.rule.isRepeating, let due = base.remote.dueDate, let container = store.calendar(withIdentifier: base.containerID) {
            let day = calendar.startOfDay(for: due)
            let predicate = store.predicateForEvents(withStart: day, end: day.addingTimeInterval(2 * 86_400), calendars: [container])
            if let occurrence = store.events(matching: predicate).first(where: { $0.calendarItemExternalIdentifier == externalID }) {
                return occurrence
            }
        }
        return store.calendarItems(withExternalIdentifier: externalID).lazy.compactMap { $0 as? EKEvent }.first
            ?? base.deviceID.flatMap { store.calendarItem(withIdentifier: $0) as? EKEvent }
    }

    private func fill(_ reminder: EKReminder, with values: MirrorFields, fields: Set<MirrorField>, calendar: Calendar) {
        if fields.contains(.title) { reminder.title = values.title }
        if fields.contains(.notes) { reminder.notes = values.notes.isEmpty ? nil : values.notes }
        if fields.contains(.link) { reminder.url = URL(string: values.link) }
        if fields.contains(.priority) { reminder.priority = values.priority.eventKitValue }
        if fields.contains(.date) || fields.contains(.rule) {
            reminder.dueDateComponents = values.dueDate.map { due in
                let parts: Set<Calendar.Component> = values.isAllDay ? [.year, .month, .day] : [.year, .month, .day, .hour, .minute]
                var components = calendar.dateComponents(parts, from: due)
                components.calendar = Calendar(identifier: .gregorian)
                return components
            }
            reminder.recurrenceRules = values.dueDate == nil ? nil : recurrence(values.rule)
        }
        if fields.contains(.completion) { reminder.isCompleted = values.isCompleted }
    }

    private func fill(_ event: EKEvent, with values: MirrorFields, fields: Set<MirrorField>, calendar: Calendar) {
        if fields.contains(.title) || fields.contains(.completion) {
            event.title = CalendarCheckmark.title(values.title, isCompleted: values.isCompleted)
        }
        if fields.contains(.notes) { event.notes = values.notes.isEmpty ? nil : values.notes }
        if fields.contains(.location) { event.location = values.location.isEmpty ? nil : values.location }
        if fields.contains(.link) { event.url = URL(string: values.link) }
        if fields.contains(.date) || fields.contains(.duration), let due = values.dueDate {
            event.isAllDay = values.isAllDay
            if values.isAllDay {
                let start = calendar.startOfDay(for: due)
                event.startDate = start
                event.endDate = calendar.date(byAdding: .day, value: max(0, values.durationMinutes / 1440 - 1), to: start) ?? start
            } else {
                event.startDate = due
                event.endDate = due.addingTimeInterval(TimeInterval(max(values.durationMinutes, 0) == 0 ? 3600 : values.durationMinutes * 60))
            }
        }
        if fields.contains(.rule) { event.recurrenceRules = recurrence(values.rule) }
    }

    private func recurrence(_ rule: RepeatRule) -> [EKRecurrenceRule]? {
        guard rule.mode == .fixed else { return nil }
        let frequency: EKRecurrenceFrequency
        switch rule.unit {
        case .day: frequency = .daily
        case .week: frequency = .weekly
        case .month: frequency = .monthly
        case .year: frequency = .yearly
        }
        return [EKRecurrenceRule(recurrenceWith: frequency, interval: rule.interval, end: nil)]
    }

    /// Stand, den das Gegenstück nach dem Schreiben haben sollte.
    private func expected(_ values: MirrorFields, kind: MirrorKind) -> MirrorFields {
        var copy = values
        switch kind {
        case .reminder:
            copy.location = ""
            copy.durationMinutes = 0
        case .event:
            copy.priority = .none
            if !copy.isAllDay && copy.durationMinutes == 0 { copy.durationMinutes = 60 }
        }
        return copy
    }

    private func report(_ error: Error) {
        lastError = L("Schreiben nicht möglich: \(error.localizedDescription)", "Could not write: \(error.localizedDescription)")
    }

    // MARK: Speichern

    private func persist() {
        AppSettings.defaults.set(try? JSONEncoder().encode(links), forKey: SettingsKey.mirrorLinks)
        persistState()
    }

    private func persistState() {
        guard let data = try? state.encoded() else { return }
        try? FileManager.default.createDirectory(at: Self.stateURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: Self.stateURL, options: .atomic)
    }

    enum MirrorError: LocalizedError {
        case noAccount

        var errorDescription: String? {
            L("Es wurde kein Konto für Erinnerungen gefunden.", "No account for reminders was found.")
        }
    }
}
