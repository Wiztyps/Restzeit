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
    /// Die Liste in Restzeit entstand erst durch diese Verbindung.
    var madeCategory = false
    /// Eigener Kalender bzw. eigene Liste „Restzeit“: enthält Kopien aller Einträge, die sonst nirgends hingehören.
    var isHome = false

    var id: String { containerID }

    /// Feiertage, Geburtstage und alles mit „Nur anzeigen“: steht nur im Kalender der App.
    var isShownOnly: Bool { kind == .event && mode == .show }
}

/// Gleicht Einträge mit Kalender und Erinnerungen ab – in beide Richtungen.
///
/// Entscheidungen trifft `MirrorPlanner` (getestet), hier wird gelesen und geschrieben. iOS weckt Apps bei
/// Kalenderänderungen nicht auf: Der Abgleich läuft beim Öffnen, bei Änderungen während die App offen ist
/// und gelegentlich im Hintergrund.
///
/// Mit der Automatik (`connectEverything`) ist alles verbunden: Aufgaben stehen in Erinnerungen, Ereignisse im
/// Kalender. Was in keiner verbundenen Liste liegt, kommt in „Restzeit“. Apples Kalender zeigt beides an.
@MainActor
@Observable
final class MirrorService {
    static let shared = MirrorService()

    private(set) var links: [MirrorLink]
    /// Neue Listen und Kalender kommen von selbst dazu, eigene Einträge stehen unter „Restzeit“.
    private(set) var isAutomatic: Bool
    private(set) var isSyncing = false
    private(set) var lastSync: Date?
    private(set) var lastError: String?
    /// Der eigene Kalender oder die eigene Liste ist nicht mehr da.
    private(set) var isHomeMissing = false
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
    /// Seit dem Start im Kalender Gelöschtes. „Rückgängig“ muss es dort neu anlegen.
    @ObservationIgnored private var deletedKeys: Set<String> = []
    /// „Restzeit“ ließ sich in keinem Konto anlegen.
    @ObservationIgnored private var homeProblem: String?
    /// Der erste Abgleich nach „Verbinden“.
    @ObservationIgnored private var isFreshlyConnected = false
    /// Listen nach Kennung, nur während eines Laufs gefüllt.
    @ObservationIgnored private var categoryCache: [UUID: ItemCategory] = [:]
    @ObservationIgnored private var access: CalendarImportService { .shared }

    private static var stateURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("mirror-state.json")
    }

    private init() {
        let stored = AppSettings.defaults.data(forKey: SettingsKey.mirrorLinks)
            .flatMap { try? JSONDecoder().decode([MirrorLink].self, from: $0) } ?? []
        let known = stored.isEmpty ? nil : (try? Data(contentsOf: Self.stateURL)).map(MirrorState.decode)
        links = stored
        isAutomatic = AppSettings.defaults.bool(forKey: SettingsKey.mirrorAutomatic)
        state = known ?? MirrorState()
        lastSync = known?.lastSync
    }

    /// Die Automatik läuft, oder mindestens ein Kalender wird abgeglichen.
    var isConfigured: Bool { isAutomatic || links.contains { $0.mode == .mirror } }

    private var homeIDs: Set<String> { Set(links.filter(\.isHome).map(\.containerID)) }

    /// Von Hand abgeschaltete Listen und Kalender lässt die Automatik in Ruhe.
    private var switchedOff: Set<String> {
        get { AppSettings.stringSet(forKey: SettingsKey.mirrorOff) }
        set { AppSettings.setStringSet(newValue, forKey: SettingsKey.mirrorOff) }
    }

    func link(for containerID: String) -> MirrorLink? { links.first { $0.containerID == containerID } }

    func link(forCategory id: UUID?) -> MirrorLink? {
        guard let id else { return nil }
        return links.first { $0.mode == .mirror && $0.categoryID == id }
    }

    func isHome(_ containerID: String) -> Bool { homeIDs.contains(containerID) }

    /// Kopie in „Restzeit“: Sie verschwindet mit dem Eintrag, ohne Rückfrage.
    func isOwnCopy(_ item: CountdownItem) -> Bool {
        guard let key = item.sourceIdentifier, let base = state.bases[key] else { return false }
        return homeIDs.contains(base.containerID)
    }

    // MARK: Einrichten

    /// Ein Tipp für alles: fragt nach dem Zugriff und verbindet Kalender und Erinnerungen vollständig.
    /// Liefert `false`, wenn beides abgelehnt wurde.
    func connectEverything(context: ModelContext) async -> Bool {
        access.refreshStatus()
        if !access.hasEventAccess { await access.requestEventAccess() }
        if !access.hasReminderAccess { await access.requestReminderAccess() }
        guard access.hasEventAccess || access.hasReminderAccess else { return false }
        isAutomatic = true
        AppSettings.defaults.set(true, forKey: SettingsKey.mirrorAutomatic)
        isFreshlyConnected = true
        await sync(context: context)
        isFreshlyConnected = false
        return true
    }

    /// Der eigene Kalender oder die eigene Liste wurde in den Apps von Apple gelöscht: neu anlegen und wieder füllen.
    func recreateHomes(context: ModelContext) async {
        let gone = Set(links.filter { $0.isHome && access.store.calendar(withIdentifier: $0.containerID) == nil }.map(\.containerID))
        guard !gone.isEmpty else { return }
        let keys = Set(state.bases.filter { gone.contains($0.value.containerID) }.map(\.key))
        links.removeAll { gone.contains($0.containerID) }
        for key in keys { state.bases[key] = nil }
        for item in (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? [] {
            if let key = item.sourceIdentifier, keys.contains(key) { item.sourceIdentifier = nil }
        }
        persist()
        ItemActions.save(context)
        await sync(context: context)
    }

    /// Beendet die Automatik. In Kalender und Erinnerungen bleibt alles stehen. `removingImported` nimmt aus
    /// Restzeit wieder heraus, was von dort kam.
    func disconnectEverything(removingImported: Bool, context: ModelContext) {
        if removingImported { removeImported(from: Set(links.map(\.containerID)), context: context) }
        disconnectAll()
        ItemActions.save(context)
    }

    /// Wie viele Einträge in Restzeit aus diesem Kalender oder dieser Liste stammen (`nil` = aus allen).
    /// Was in „Restzeit“ steht, zählt als eigener Eintrag.
    func importedCount(from containerID: String? = nil) -> Int { importedKeys(from: containerID.map { [$0] }).count }

    private func importedKeys(from containerIDs: Set<String>?) -> Set<String> {
        let homes = homeIDs
        return Set(state.bases.filter { _, base in
            base.isImported && !homes.contains(base.containerID) && (containerIDs?.contains(base.containerID) ?? true)
        }.map(\.key))
    }

    private func removeImported(from containerIDs: Set<String>, context: ModelContext) {
        let keys = importedKeys(from: containerIDs)
        let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        var remaining = Set<UUID>()
        for item in items {
            if let key = item.sourceIdentifier, keys.contains(key) {
                context.delete(item)
            } else if let category = item.category {
                remaining.insert(category.id)
            }
        }
        for key in keys { state.bases[key] = nil }
        // Listen, die es nur wegen der Verbindung gab und die jetzt leer sind
        let made = Set(links.filter { $0.madeCategory && containerIDs.contains($0.containerID) }.compactMap(\.categoryID)).subtracting(remaining)
        for category in (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? [] where made.contains(category.id) { context.delete(category) }
    }

    /// Schaltet einen Kalender bzw. eine Liste ein, um oder aus.
    func setMode(
        _ mode: MirrorMode?, for info: CalendarImportService.CalendarInfo, kind: MirrorKind,
        removingImported: Bool = false, context: ModelContext
    ) {
        let previous = link(for: info.id)
        guard previous?.mode != mode else { return }
        if previous?.mode == .mirror && mode != .mirror {
            if removingImported { removeImported(from: [info.id], context: context) }
            state.bases = state.bases.filter { $0.value.containerID != info.id }
        }
        links.removeAll { $0.containerID == info.id }
        if let mode {
            var link = MirrorLink(containerID: info.id, kind: kind, mode: mode, title: info.title)
            if mode == .mirror { assignCategory(to: &link, info: info, preferred: previous?.categoryID, context: context) }
            links.append(link)
        }
        if isAutomatic {
            if mode == nil { switchedOff.insert(info.id) } else { switchedOff.remove(info.id) }
        }
        persist()
        ItemActions.save(context)
    }

    /// Automatik: nimmt neue Listen und Kalender dazu und sorgt dafür, dass es „Restzeit“ in beiden Apps gibt.
    private func updateAutomaticLinks(context: ModelContext) {
        guard isAutomatic else { return }
        let before = links
        homeProblem = nil
        renameHomes()
        for kind in [MirrorKind.reminder, .event] where kind == .reminder ? access.hasReminderAccess : access.hasEventAccess {
            if !links.contains(where: { $0.isHome && $0.kind == kind }) {
                if let home = findHome(kind) ?? makeHome(kind) {
                    links.removeAll { $0.containerID == home.calendarIdentifier }
                    links.append(MirrorLink(containerID: home.calendarIdentifier, kind: kind, mode: .mirror, title: home.title, isHome: true))
                } else {
                    // Etwa wenn jemand die Erinnerungen-App gelöscht hat. Dann übernimmt der Kalender (siehe `target`).
                    homeProblem = kind == .reminder && access.hasEventAccess
                        ? L("In Erinnerungen ließ sich keine Liste „\(AppInfo.name)“ anlegen. Deine Aufgaben mit Termin stehen so lange im Kalender.",
                            "No “\(AppInfo.name)” list could be created in Reminders. Until then, your tasks with a date are kept in the calendar.")
                        : L("„\(AppInfo.name)“ ließ sich in keinem deiner Konten anlegen. Schalte iCloud für Kalender und Erinnerungen ein.",
                            "“\(AppInfo.name)” could not be created in any of your accounts. Turn on iCloud for Calendar and Reminders.")
                }
            }
            let off = switchedOff
            for info in access.calendars(for: kind == .reminder ? .reminder : .event) {
                guard self.link(for: info.id) == nil, !off.contains(info.id), !AppName.all.contains(info.title) else { continue }
                // Feiertage, Geburtstage und Abos lassen sich nicht ändern. Sie stehen nur im Kalender der App.
                let mode: MirrorMode = kind == .reminder || info.isWritable ? .mirror : .show
                var link = MirrorLink(containerID: info.id, kind: kind, mode: mode, title: info.title)
                if mode == .mirror { assignCategory(to: &link, info: info, preferred: nil, context: context) }
                links.append(link)
            }
        }
        if links != before { persist() }
    }

    /// Bekommt die App einen neuen Namen, heißen auch ihr Kalender und ihre Liste neu.
    private func renameHomes() {
        for index in links.indices where links[index].isHome && links[index].title != AppInfo.name && AppName.all.contains(links[index].title) {
            guard let container = access.store.calendar(withIdentifier: links[index].containerID), container.allowsContentModifications else { continue }
            isWriting = true
            defer { finishWriting() }
            container.title = AppInfo.name
            guard (try? access.store.saveCalendar(container, commit: true)) != nil else { continue }
            links[index].title = AppInfo.name
        }
    }

    /// Auf einem anderen Gerät schon angelegt (kommt über iCloud) oder nach einer Neuinstallation noch da.
    private func findHome(_ kind: MirrorKind) -> EKCalendar? {
        access.store.calendars(for: kind == .event ? .event : .reminder).first { AppName.all.contains($0.title) && $0.allowsContentModifications }
    }

    private func makeHome(_ kind: MirrorKind) -> EKCalendar? {
        let store = access.store
        let standard = kind == .event ? store.defaultCalendarForNewEvents : store.defaultCalendarForNewReminders()
        // iCloud zuerst, dann erscheint alles auch auf anderen Geräten. Manche Konten erlauben keine neuen Kalender.
        let cloud = store.sources.filter { $0.sourceType == .calDAV && $0.title.localizedCaseInsensitiveContains("icloud") }
        let local = store.sources.filter { $0.sourceType == .local }
        var candidates = cloud.map(\.sourceIdentifier)
        if let source = standard?.source { candidates.append(source.sourceIdentifier) }
        candidates += local.map(\.sourceIdentifier)
        var tried = Set<String>()
        isWriting = true
        defer { finishWriting() }
        for identifier in candidates where tried.insert(identifier).inserted {
            guard let source = store.source(withIdentifier: identifier) else { continue }
            let container = EKCalendar(for: kind == .event ? .event : .reminder, eventStore: store)
            container.title = AppInfo.name
            container.cgColor = UIColorBridge.cgColor(hex: ColorPalette.brandHex)
            container.source = source
            do {
                try store.saveCalendar(container, commit: true)
                return container
            } catch {
                print("„\(AppInfo.name)“ ließ sich in „\(source.title)“ nicht anlegen: \(error.localizedDescription)")
                store.reset()
            }
        }
        return nil
    }

    /// Nach einer vollständigen Synchronisierung kann iOS einem Kalender eine neue Kennung geben. Gleiche Art,
    /// gleicher Name, und mindestens ein bekannter Eintrag liegt darin: Dann ist es derselbe.
    private func rebindLostContainers() {
        var changed = false
        for kind in [MirrorKind.reminder, .event] {
            let containers = access.calendars(for: kind == .reminder ? .reminder : .event)
            guard !containers.isEmpty else { continue }
            let present = Set(containers.map(\.id))
            for index in links.indices where links[index].kind == kind && !present.contains(links[index].containerID) {
                let lost = links[index]
                let linked = Set(links.map(\.containerID))
                let candidates = containers.filter { $0.title == lost.title && !linked.contains($0.id) }
                guard candidates.count == 1, let match = candidates.first else { continue }
                let known = state.bases.filter { $0.value.containerID == lost.containerID }.map(\.key)
                let isSame = known.isEmpty || known.prefix(20).contains { key in
                    access.store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key)).contains { $0.calendar?.calendarIdentifier == match.id }
                }
                guard isSame else { continue }
                links[index].containerID = match.id
                for (key, base) in state.bases where base.containerID == lost.containerID { state.bases[key]?.containerID = match.id }
                changed = true
            }
        }
        if changed { persist() }
    }

    /// Verbindet eine vorhandene Liste mit einem Kalender (`nil` = trennen).
    func connect(_ category: ItemCategory, to info: CalendarImportService.CalendarInfo?, kind: MirrorKind) {
        let previous = links.filter { $0.mode == .mirror && $0.categoryID == category.id && (info == nil || $0.kind == kind) }.map(\.containerID)
        links.removeAll { previous.contains($0.containerID) || $0.containerID == info?.id }
        if let info { links.append(MirrorLink(containerID: info.id, kind: kind, mode: .mirror, title: info.title, categoryID: category.id)) }
        if isAutomatic {
            switchedOff.formUnion(previous)
            if let info { switchedOff.remove(info.id) }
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
        connect(category, to: .init(id: list.calendarIdentifier, title: list.title, sourceTitle: source.title, colorHex: category.colorHex, isWritable: true), kind: .reminder)
    }

    /// Sucht die passende Liste in Restzeit oder legt sie an. Eine Erinnerungsliste und ein Kalender mit demselben
    /// Namen („Privat“) teilen sich eine Liste.
    private func assignCategory(to link: inout MirrorLink, info: CalendarImportService.CalendarInfo, preferred: UUID?, context: ModelContext) {
        let categories = (try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []
        let kind = link.kind
        let taken = Set(links.filter { $0.kind == kind }.compactMap(\.categoryID))
        if let match = categories.first(where: { $0.id == preferred })
            ?? categories.first(where: { $0.name.caseInsensitiveCompare(info.title) == .orderedSame && !taken.contains($0.id) }) {
            link.categoryID = match.id
            return
        }
        let created = ItemCategory(
            name: info.title,
            colorHex: info.colorHex ?? ColorPalette.brandHex,
            symbolName: SymbolGuesser.symbol(for: info.title, kind: .event),
            sortOrder: (categories.map(\.sortOrder).max() ?? -1) + 1,
            spaceRaw: Self.isWorkTitle(info.title) || (!isAutomatic && AppSettings.workspace == .work) ? Workspace.work.rawValue : ""
        )
        context.insert(created)
        try? context.save()
        link.categoryID = created.id
        link.madeCategory = true
    }

    private static func isWorkTitle(_ title: String) -> Bool {
        ["arbeit", "work", "büro", "office", "job"].contains(title.lowercased())
    }

    /// Trennt alle Verbindungen (vor „Alle Daten löschen“). Kalender und Erinnerungen bleiben, wie sie sind.
    func disconnectAll() {
        links = []
        isHomeMissing = false
        isAutomatic = false
        AppSettings.defaults.set(false, forKey: SettingsKey.mirrorAutomatic)
        switchedOff = []
        state = MirrorState()
        heldDeletions = 0
        persist()
    }

    /// Nach „Ersetzen“ durch eine Sicherung: alles neu verknüpfen, damit nichts als gelöscht gilt.
    func relink(context: ModelContext) {
        guard isConfigured else { return }
        state.bases = [:]
        let existing = Set(((try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []).map(\.id))
        for index in links.indices where links[index].mode == .mirror && !links[index].isHome {
            if let id = links[index].categoryID, existing.contains(id) { continue }
            var link = links[index]
            let info = CalendarImportService.CalendarInfo(id: link.containerID, title: link.title, sourceTitle: "", colorHex: nil, isWritable: true)
            assignCategory(to: &link, info: info, preferred: nil, context: context)
            links[index] = link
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

    /// Ein gelöschter Eintrag kommt zurück. Liefert `false`, wenn sein Gegenstück im Kalender schon weg ist;
    /// dann zählt er als neu.
    func entryRestored(key: String) -> Bool {
        if deletedKeys.remove(key) != nil { return false }
        let wasIgnored = state.ignored.remove(key) != nil
        let wasRequested = state.deletionRequests.remove(key) != nil
        if wasIgnored || wasRequested { persistState() }
        guard let kind = MirrorKey.kind(of: key), kind == .event ? access.hasEventAccess : access.hasReminderAccess else { return true }
        // Aus „Zuletzt gelöscht“ kommt mancher Eintrag erst nach Tagen zurück.
        return !access.store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key)).isEmpty
    }

    func categoryMerged(from old: UUID, into new: UUID) {
        guard links.contains(where: { $0.categoryID == old }) else { return }
        for index in links.indices where links[index].categoryID == old { links[index].categoryID = new }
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

    /// `refreshingAccounts`: iOS soll Neues vorher von den Servern (iCloud, Google …) holen. Was danach eintrifft,
    /// meldet iOS als Änderung, dann läuft der Abgleich noch einmal.
    func sync(context: ModelContext, refreshingAccounts: Bool = false) async {
        // Mit dem leeren Notfall-Speicher (Datenbank nicht lesbar) sähe alles wie gelöscht aus.
        guard isConfigured, DataStack.startupError == nil else { return }
        guard !isSyncing else {
            // Der laufende Abgleich hängt noch eine Runde an. Wer hier wartet, findet danach alles erledigt vor.
            needsAnotherRun = true
            while isSyncing && !Task.isCancelled { try? await Task.sleep(for: .milliseconds(60)) }
            return
        }
        access.refreshStatus()
        rebindLostContainers()
        updateAutomaticLinks(context: context)
        guard !activeLinks.isEmpty else {
            lastError = homeProblem ?? L("\(AppInfo.name) hat keinen Zugriff auf Kalender oder Erinnerungen.", "\(AppInfo.name) has no access to Calendar or Reminders.")
            return
        }
        if refreshingAccounts { access.store.refreshSourcesIfNecessary() }
        isSyncing = true
        defer { isSyncing = false }

        repeat {
            needsAnotherRun = false
            await run(activeLinks, context: context)
            if needsAnotherRun { updateAutomaticLinks(context: context) }
        } while needsAnotherRun
    }

    private var activeLinks: [MirrorLink] {
        links.filter { link in
            guard link.mode == .mirror else { return false }
            return link.kind == .reminder ? access.hasReminderAccess : access.hasEventAccess
        }
    }

    private func run(_ active: [MirrorLink], context: ModelContext) async {
        let store = access.store
        // Fehlt ein ganzer Kalender (Konto abgemeldet), bleibt in Restzeit alles stehen.
        let available = Set((store.calendars(for: .event) + store.calendars(for: .reminder)).map(\.calendarIdentifier))
        var usable = active.filter { available.contains($0.containerID) }
        let lost = active.filter { !available.contains($0.containerID) }
        isHomeMissing = lost.contains(where: \.isHome)
        lastError = lost.isEmpty ? homeProblem : L(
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

        // Wurde währenddessen ein Kalender abgeschaltet, zählt er nicht mehr mit.
        let stillLinked = Set(links.filter { $0.mode == .mirror }.map(\.containerID))
        usable.removeAll { !stillLinked.contains($0.containerID) }
        guard !usable.isEmpty else { return }
        let found = read.items.filter { stillLinked.contains($0.remote.containerID) || state.bases[$0.remote.key] != nil }

        categoryCache = Dictionary(((try? context.fetch(FetchDescriptor<ItemCategory>())) ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        defer { categoryCache = [:] }
        var items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
        rename(read.renamed, items: items)
        var remotes = Dictionary(found.map { ($0.remote.key, $0) }, uniquingKeysWith: { first, _ in first })
        let cleaned = cleanUpPastEvents(&items, remotes: remotes, now: now, calendar: calendar, context: context)
        for key in cleaned { remotes[key] = nil }
        detachOldImports(items, usable: usable, remotes: remotes, now: now)
        followKindChanges(items, usable: usable)
        let movedLocally = followListChanges(items, usable: usable, remotes: remotes)
        let locals = items.compactMap { local(for: $0, usable: usable, remotes: remotes, now: now, calendar: calendar) }
        let itemByID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let localByKey = Dictionary(locals.compactMap { entry in entry.key.map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })

        let plan = MirrorPlanner.plan(
            locals: locals,
            remotes: found.filter { remotes[$0.remote.key] != nil }.map { adjusted($0.remote, local: localByKey[$0.remote.key], item: localByKey[$0.remote.key].flatMap { itemByID[$0.itemID] }, calendar: calendar) },
            state: state,
            missingKeys: read.missing,
            calendar: calendar,
            homes: homeIDs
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

        var changedLocally = !cleaned.isEmpty || movedLocally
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

    /// Übernommene Kalendertermine verschwinden am Tag nach ihrem Ende aus Restzeit; im Kalender bleiben sie.
    /// Selbst angelegte Ereignisse zählen dagegen weiter hoch („vor 12 Tagen“).
    private func cleanUpPastEvents(
        _ items: inout [CountdownItem], remotes: [String: MirrorReader.Item], now: Date, calendar: Calendar, context: ModelContext
    ) -> Set<String> {
        let today = calendar.startOfDay(for: now)
        let homes = homeIDs
        func isOver(_ start: Date, minutes: Int) -> Bool { start.addingTimeInterval(TimeInterval(minutes * 60)) < today }
        var removed = Set<String>()
        items.removeAll { item in
            guard item.kind == .event, !item.isPinned, let key = item.sourceIdentifier, MirrorKey.kind(of: key) == .event,
                  let base = state.bases[key], base.isImported, !homes.contains(base.containerID) else { return false }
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
    ///
    /// Frisch Geändertes wartet einen Tag: Von einem anderen Gerät kommt der Eintrag oft früher an als seine Kopie im
    /// Kalender, sonst entstünde sie doppelt.
    private func detachOldImports(_ items: [CountdownItem], usable: [MirrorLink], remotes: [String: MirrorReader.Item], now: Date) {
        for item in items where isFreshlyConnected || now.timeIntervalSince(item.updatedAt) > 86_400 {
            guard let key = item.sourceIdentifier, let kind = MirrorKey.kind(of: key), state.bases[key] == nil, remotes[key] == nil,
                  let link = target(for: item, in: usable) else { continue }
            if (!isAutomatic && link.kind != kind) || access.store.calendarItems(withExternalIdentifier: MirrorKey.externalID(of: key)).isEmpty {
                item.sourceIdentifier = nil
            }
        }
    }

    /// Wird aus einer Aufgabe ein Ereignis (oder umgekehrt), zieht ihre Kopie aus „Restzeit“ in die andere App um.
    private func followKindChanges(_ items: [CountdownItem], usable: [MirrorLink]) {
        guard isAutomatic else { return }
        let homes = Set(usable.filter(\.isHome).map(\.containerID))
        for item in items where !item.isCompleted {
            guard let key = item.sourceIdentifier, let base = state.bases[key], homes.contains(base.containerID),
                  let link = target(for: item, in: usable), link.kind != MirrorKey.kind(of: key),
                  link.kind == (item.kind == .task ? .reminder : .event), link.kind == .reminder || item.hasDueDate else { continue }
            state.bases[key] = nil
            state.deletionRequests.insert(key)
            item.sourceIdentifier = nil
        }
    }

    /// Ein Wechsel der Liste gilt auf beiden Seiten. Liefert `true`, wenn sich in Restzeit etwas geändert hat.
    private func followListChanges(_ items: [CountdownItem], usable: [MirrorLink], remotes: [String: MirrorReader.Item]) -> Bool {
        let byContainer = Dictionary(usable.map { ($0.containerID, $0) }, uniquingKeysWith: { first, _ in first })
        var changed = false
        for item in items {
            guard let key = item.sourceIdentifier, let base = state.bases[key], let found = remotes[key] else { continue }
            if found.remote.containerID != base.containerID {
                // Dort in eine andere Liste verschoben. Die eigene Liste „Restzeit“ gehört zu keiner bestimmten.
                if let link = byContainer[found.remote.containerID], !link.isHome {
                    item.category = link.categoryID.flatMap { categoryCache[$0] }
                    item.sourceName = link.title
                    changed = true
                }
                state.bases[key]?.containerID = found.remote.containerID
            } else if item.category != nil, item.category?.id != base.listID, let link = target(for: item, in: usable),
                      !link.isHome, link.containerID != base.containerID, link.kind == found.remote.kind {
                // Hier in eine andere Liste verschoben. Hat sie dort kein Gegenstück, bleibt der Eintrag, wo er ist.
                if found.remote.isWritable, move(key, to: link.containerID, base: base) {
                    state.bases[key]?.containerID = link.containerID
                    item.sourceName = link.title
                } else {
                    item.category = base.listID.flatMap { categoryCache[$0] }
                    changed = true
                }
            }
            state.bases[key]?.listID = item.category?.id
        }
        return changed
    }

    private func move(_ key: String, to containerID: String, base: MirrorBase) -> Bool {
        let store = access.store
        guard let container = store.calendar(withIdentifier: containerID), container.allowsContentModifications else { return false }
        do {
            switch MirrorKey.kind(of: key) {
            case .reminder:
                guard let reminder = reminder(for: key, base: base) else { return false }
                reminder.calendar = container
                try store.save(reminder, commit: true)
            case .event:
                guard let event = event(for: key, base: base, calendar: AppFormat.calendar) else { return false }
                event.calendar = container
                try store.save(event, span: .futureEvents, commit: true)
            case nil:
                return false
            }
            return true
        } catch {
            store.reset()
            report(error)
            return false
        }
    }

    /// Wohin ein Eintrag gehört, der noch kein Gegenstück hat.
    private func target(for item: CountdownItem, in usable: [MirrorLink]) -> MirrorLink? {
        let own = usable.filter { $0.categoryID != nil && $0.categoryID == item.category?.id }
        // Aufgaben passen in Erinnerungen (dort lässt sich abhaken), Ereignisse in den Kalender.
        let wanted: MirrorKind = item.kind == .task ? .reminder : .event
        if let fitting = own.first(where: { $0.kind == wanted }) { return fitting }
        guard isAutomatic else { return own.first }
        return usable.first { $0.isHome && $0.kind == wanted } ?? own.first ?? usable.first { $0.isHome }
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
        guard let link = target(for: item, in: usable),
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
            state.bases[key]?.isImported = true
            return true

        case .adopt(let id, let key):
            guard let item = items[id], let found = remotes[key] else { return false }
            let joined = joinList(item, found: found, links: links)
            remember(item, found: found, now: now, calendar: calendar)
            return joined

        case .updateLocal(let id, let key, let fields):
            guard let item = items[id], let found = remotes[key] else { return false }
            write(found.remote, fields: fields, to: item, calendar: calendar)
            item.touch()
            _ = joinList(item, found: found, links: links)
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
            TrashBin.keep(item, in: context)
            context.delete(item)
            return true

        case .createRemote(let id):
            guard let item = items[id], let link = target(for: item, in: links) else { return false }
            return createRemote(item, link: link, now: now, calendar: calendar)

        case .updateRemote(let id, let key, let fields):
            guard let item = items[id] else { return false }
            // Erste Verknüpfung mit einer jüngeren Fassung in Restzeit: erst merken, dann schreiben.
            var joined = false
            if item.sourceIdentifier != key || state.bases[key] == nil, let found = remotes[key] {
                joined = joinList(item, found: found, links: links)
                remember(item, found: found, now: now, calendar: calendar)
            }
            updateRemote(item, key: key, fields: fields, now: now, calendar: calendar)
            return joined

        case .deleteRemote(let key):
            deleteRemote(key)
            return false
        }
    }

    /// Ein Eintrag ohne Liste, der sich in einem Kalender wiederfindet, bekommt dessen Liste.
    private func joinList(_ item: CountdownItem, found: MirrorReader.Item, links: [MirrorLink]) -> Bool {
        guard item.category == nil, item.sourceName == nil,
              let link = links.first(where: { $0.containerID == found.remote.containerID }) else { return false }
        item.sourceName = link.title
        guard let category = link.categoryID.flatMap({ categoryCache[$0] }) else { return false }
        item.category = category
        return true
    }

    private func remember(_ item: CountdownItem, found: MirrorReader.Item, now: Date, calendar: Calendar) {
        let wasImported = state.bases[found.remote.key]?.isImported ?? false
        if let old = item.sourceIdentifier, old != found.remote.key { state.bases[old] = nil }
        item.sourceIdentifier = found.remote.key
        item.isComplexSeries = found.remote.isComplexSeries
        state.ignored.remove(found.remote.key)
        state.bases[found.remote.key] = MirrorBase(
            itemID: item.id, containerID: found.remote.containerID,
            local: fields(of: item, now: now, calendar: calendar), remote: found.remote.fields,
            syncedAt: now, deviceID: found.deviceID, isImported: wasImported, listID: item.category?.id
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
        item.category = link?.categoryID.flatMap { categoryCache[$0] }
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
                syncedAt: now, deviceID: created.calendarItemIdentifier, listID: item.category?.id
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
        var written = changed
        do {
            switch kind {
            case .reminder:
                guard let reminder = reminder(for: key, base: base) else { return }
                fill(reminder, with: values, fields: written, calendar: calendar)
                try store.save(reminder, commit: true)
            case .event:
                guard let event = event(for: key, base: base, calendar: calendar) else { return }
                // Bei Terminen mit Teilnehmern bekämen alle eine Änderung zugeschickt. Das Häkchen bleibt dann nur hier.
                if event.hasAttendees { written.remove(.completion) }
                if !written.isEmpty {
                    fill(event, with: values, fields: written, calendar: calendar)
                    try store.save(event, span: event.hasRecurrenceRules ? .futureEvents : .thisEvent, commit: true)
                }
            }
            var remote = base.remote
            let target = expected(values, kind: kind)
            for field in written { remote.copy(field, from: target) }
            state.bases[key] = MirrorBase(
                itemID: item.id, containerID: base.containerID, local: values, remote: remote, syncedAt: now, deviceID: base.deviceID,
                isImported: base.isImported, listID: base.listID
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
            state.bases[key] = nil
            deletedKeys.insert(key)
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
            event.title = CalendarCheckmark.title(values.title, isCompleted: values.isCompleted && !event.hasAttendees)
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
