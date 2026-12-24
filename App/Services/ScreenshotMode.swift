#if DEBUG
import Foundation
import RestzeitCore
import SwiftData

/// Bilder für den App Store: startet die App mit Beispieldaten gleich auf einer bestimmten Seite.
///
/// Nur in Builds aus Xcode. „Store-Bilder aufnehmen.command“ ruft die App dafür im Simulator auf mit
/// „-bild <Seite>“, „-sprache de|en“ und auf Wunsch „-farbe <Farbthema>“ und „-aussehen dunkel“.
/// Die Datenbank liegt dabei nur im Arbeitsspeicher, echte Einträge bleiben unberührt.
enum ScreenshotMode {
    enum Page: String {
        case alles, schreiben, listen, kalender, statistik, eintrag, dunkel, arbeit
        /// Spielmodus, dafür mit Punktestand und Belohnungen.
        case schlange, belohnung
        /// Dazu ein Termin in gut einer Stunde, damit der Countdown auf dem Sperrbildschirm läuft.
        case sperre
        /// Die Widgets selbst, ohne Home-Bildschirm.
        case widgets
    }

    private static func argument(_ name: String) -> String? { UserDefaults.standard.string(forKey: name) }

    /// `nil` im normalen Betrieb.
    static let page = argument("bild").flatMap { Page(rawValue: $0) }

    /// iOS 26 zeigt das Suchfeld gleich beim Öffnen, iOS 27 erst beim Ziehen. Auf den Bildern bleibt es eingeklappt.
    static var showsSearch: Bool { page == nil }

    private static var isPlayful: Bool { page == .schlange || page == .belohnung }

    /// Text im Schreibfeld, damit zu sehen ist, was die App daraus erkennt.
    static var quickEntryText: String? {
        page == .schreiben ? L("Pizza Freitag 19 Uhr, Kantstr. 5", "Pizza Friday 7 pm, 5 Main St") : nil
    }

    /// Vor dem ersten Bild: Einführung und Angebote überspringen, Aussehen und Ansicht festlegen.
    static func prepare() {
        guard let page else { return }
        let defaults = AppSettings.defaults
        let color = argument("farbe").flatMap(ThemeID.init(rawValue:))
        let isDark = page == .dunkel || argument("aussehen") == "dunkel"
        defaults.set(true, forKey: SettingsKey.hasOnboarded)
        defaults.set(News.version, forKey: SettingsKey.newsSeen)
        defaults.set(true, forKey: SettingsKey.connectOffered)
        defaults.set(argument("sprache") ?? LanguageChoice.system.rawValue, forKey: SharedKey.language)
        defaults.set((isDark ? AppearanceChoice.dark : .light).rawValue, forKey: SettingsKey.appearance)
        defaults.set((color.flatMap { ThemeID.selectable.contains($0) ? $0 : nil } ?? .standard).rawValue, forKey: SharedKey.colorTheme)
        defaults.set((page == .listen ? OverviewMode.lists : .all).rawValue, forKey: SettingsKey.startMode)
        defaults.set(page == .arbeit, forKey: SettingsKey.workspacesEnabled)
        defaults.set((page == .arbeit ? Workspace.work : .personal).rawValue, forKey: SettingsKey.workspace)
        defaults.set(isPlayful, forKey: SettingsKey.hannahUnlocked)
        defaults.set(isPlayful, forKey: SharedKey.hannahActive)
        defaults.set((color == .hannahmarine ? ThemeID.hannahmarine : .hannahconda).rawValue, forKey: SharedKey.hannahColor)
        defaults.set((page == .sperre ? CountdownScope.all : .off).rawValue, forKey: SettingsKey.countdownScope)
        defaults.removeObject(forKey: SettingsKey.shownCountdowns)
    }

    /// Sobald die Datenbank offen ist.
    @MainActor
    static func fill(_ context: ModelContext) {
        guard let page else { return }
        insertHome(into: context, page: page)
        if page == .arbeit { insertWork(into: context) }
        let router = AppRouter.shared
        switch page {
        case .alles, .listen, .dunkel, .arbeit, .schlange, .sperre, .widgets:
            break
        case .belohnung:
            router.selectedTab = .rewards
        case .kalender:
            router.selectedTab = .calendar
        case .statistik:
            router.selectedTab = .statistics
        case .schreiben:
            Task {
                try? await Task.sleep(for: .seconds(1))
                router.showQuickEntry()
            }
        case .eintrag:
            let title = L("Ölwechsel", "Oil change")
            let items = (try? context.fetch(FetchDescriptor<CountdownItem>())) ?? []
            if let item = items.first(where: { $0.title == title }) { router.open(itemID: item.id) }
        }
    }

    /// Einträge für zu Hause: gut gefüllt, mit genug Verlauf für die Statistik. Die Uhrzeiten setzen einen Vormittag voraus.
    @MainActor
    private static func insertHome(into context: ModelContext, page: Page) {
        let calendar = AppFormat.calendar
        let now = Date.now
        let today = calendar.noon(of: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }
        func time(_ offset: Int, _ hour: Int, _ minute: Int = 0) -> Date { calendar.date(on: day(offset), hour: hour, minute: minute) }

        var order = 0
        func list(_ name: String, _ hex: String, _ symbol: String) -> ItemCategory {
            let created = ItemCategory(name: name, colorHex: hex, symbolName: symbol, sortOrder: order)
            order += 1
            context.insert(created)
            return created
        }
        let personal = list(L("Persönlich", "Personal"), "#7A4FC3", "heart.fill")
        let household = list(L("Haushalt", "Household"), "#1F8A5B", "house.fill")
        let finance = list(L("Finanzen", "Finances"), "#B4690E", L("eurosign.circle.fill", "dollarsign.circle.fill"))
        let car = list(L("Auto", "Car"), "#2A7AB8", "car.fill")
        let health = list(L("Gesundheit", "Health"), "#C2305E", "cross.case.fill")

        /// `done`: Erledigungen als (Termin vor so vielen Tagen, Tage Verspätung).
        func add(
            _ title: String, _ schedule: ItemSchedule, _ symbol: String, _ list: ItemCategory,
            _ details: EntryDetails = EntryDetails(), pinned: Bool = false, done: [(ago: Int, late: Int)] = []
        ) {
            let item = CountdownItem(title: title, schedule: schedule, symbolName: symbol, isPinned: pinned)
            item.details = details
            context.insert(item)
            item.category = list
            for entry in done {
                let record = CompletionRecord(completedAt: day(entry.late - entry.ago), dueDate: day(-entry.ago))
                context.insert(record)
                record.item = item
            }
        }
        func weekly(_ next: Int, every interval: Int = 1, unit: IntervalUnit = .week) -> ItemSchedule {
            // Der Anker muss auf demselben Rhythmus liegen wie der Termin.
            ItemSchedule(kind: .task, dueDate: day(next), rule: RepeatRule(mode: .fixed, interval: interval, unit: unit),
                         anchorDate: calendar.adding(unit, value: -(unit == .year ? 2 : 12) * interval, to: day(next)))
        }
        func after(_ next: Int, months: Int, last: Int) -> ItemSchedule {
            ItemSchedule(kind: .task, dueDate: day(next), rule: RepeatRule(mode: .afterCompletion, interval: months, unit: .month),
                         anchorDate: day(next), lastCompletedAt: day(-last))
        }

        add(L("Urlaub am Gardasee", "Trip to Lake Garda"), ItemSchedule(kind: .event, dueDate: day(46)), "beach.umbrella.fill", personal,
            EntryDetails(durationMinutes: 10 * 1440), pinned: true)

        if page == .sperre {
            let departure = Date(timeIntervalSinceReferenceDate: ((now.timeIntervalSinceReferenceDate + 84 * 60) / 300).rounded() * 300)
            add(L("Zug nach München", "Train to Munich"), ItemSchedule(kind: .event, dueDate: departure, isAllDay: false), "tram.fill", personal,
                EntryDetails(location: L("Gleis 7", "Platform 7"), durationMinutes: 240))
        }

        // Überfällig und heute
        add(L("Wasserfilter wechseln", "Change the water filter"), after(-3, months: 2, last: 64), "drop.fill", household, done: [(65, 1)])
        add(L("Pflanzen gießen", "Water the plants"), weekly(0), "leaf.fill", household,
            done: [(7, 0), (14, 0), (21, 0), (28, 0), (35, 1), (42, 0), (49, 2), (56, 0)])
        add(L("Paket abholen", "Pick up the parcel"), ItemSchedule(kind: .task, dueDate: time(0, 18), isAllDay: false), "shippingbox.fill", personal)
        add(L("Kino mit Lea", "Movie night with Lea"), ItemSchedule(kind: .event, dueDate: time(0, 20, 15), isAllDay: false), "popcorn.fill", personal,
            EntryDetails(location: L("Filmpalast", "Grand Cinema"), durationMinutes: 130))

        // Ohne Termin
        add(L("Fotos sortieren", "Sort photos"), .unscheduled(kind: .task, createdAt: now), "camera.fill", personal,
            EntryDetails(checklist: Checklist.encode([
                ChecklistEntry(text: L("Doppelte löschen", "Delete duplicates"), isDone: true),
                ChecklistEntry(text: L("Album für den Sommer anlegen", "Create an album for the summer")),
                ChecklistEntry(text: L("Abzüge bestellen", "Order prints"))
            ])))
        add(L("Fahrrad zur Werkstatt", "Take the bike in for repair"), .unscheduled(kind: .task, createdAt: now.addingTimeInterval(-60)), "bicycle", personal)

        // Die nächsten Tage
        add(L("Friseur", "Haircut"), ItemSchedule(kind: .event, dueDate: time(1, 17, 30), isAllDay: false), "scissors", personal, EntryDetails(durationMinutes: 45))
        add(L("Laufen gehen", "Go for a run"), weekly(1, every: 3, unit: .day), "figure.run", health,
            done: [(2, 0), (5, 0), (8, 0), (11, 0), (14, 1), (17, 0), (20, 0), (23, 0), (26, 0), (29, 0), (32, 0), (35, 2), (38, 0), (41, 1), (44, 0), (47, 0), (50, 0), (53, 1), (56, 0)])
        add(L("Müll rausbringen", "Take out the trash"), weekly(2), "trash.fill", household,
            done: [(5, 0), (12, 0), (19, 0), (26, 0), (33, 0), (40, 0), (47, 0), (54, 0)])
        add(L("Geschenk für Anna kaufen", "Buy a present for Anna"), ItemSchedule(kind: .task, dueDate: day(3)), "gift.fill", personal, EntryDetails(priority: .high))
        add(L("Grillen bei Max", "Barbecue at Max's"), ItemSchedule(kind: .event, dueDate: time(4, 16), isAllDay: false), "flame.fill", personal, EntryDetails(durationMinutes: 300))
        add(L("Konzert in der Stadthalle", "Concert at the town hall"), ItemSchedule(kind: .event, dueDate: time(11, 20), isAllDay: false), "music.note", personal,
            EntryDetails(location: L("Stadthalle", "Town hall"), durationMinutes: 150))
        add(L("Rauchmelder testen", "Test the smoke detectors"), weekly(12, unit: .year), "smoke.fill", household)
        add(L("Miete überweisen", "Pay the rent"), weekly(13, unit: .month), "eurosign.circle.fill", finance, EntryDetails(priority: .high),
            done: [(18, 0), (48, 0), (79, 0)])
        add(L("Geburtstag Anna", "Anna's birthday"),
            ItemSchedule(kind: .event, dueDate: day(23), rule: RepeatRule(mode: .fixed, interval: 1, unit: .year),
                         anchorDate: calendar.adding(.year, value: -35, to: day(23))), "gift.fill", personal)
        add(L("Ölwechsel", "Oil change"), after(65, months: 12, last: 300), "car.fill", car, done: [(305, 5), (668, 0)])
        add(L("Reisepass verlängern", "Renew the passport"), ItemSchedule(kind: .task, dueDate: day(73)), "person.text.rectangle.fill", personal)
        add(L("Zahnarzt-Kontrolle", "Dental check-up"), after(96, months: 6, last: 86), "cross.case.fill", health, done: [(86, 0)])

        guard isPlayful else { return ItemActions.save(context) }
        for (ago, amount, title) in [(1, 15, L("Laufen gehen", "Go for a run")), (2, 15, L("Müll rausbringen", "Take out the trash")), (3, 30, L("5 in Folge", "5 in a row")),
                                     (4, 15, L("Pflanzen gießen", "Water the plants")), (5, 45, L("Bad geputzt", "Bathroom cleaned"))] {
            context.insert(PointEntry(date: day(-ago), amount: amount, title: title, kind: .task, referenceID: nil))
        }
        context.insert(RewardItem(name: L("Pizzaabend", "Pizza night"), cost: 150, symbolName: "fork.knife"))
        context.insert(RewardItem(name: L("Ausschlafen", "Sleep in"), cost: 80, symbolName: "bed.double.fill"))
        context.insert(RewardItem(name: L("Neues Buch", "New book"), cost: 250, symbolName: "book.fill"))
        ItemActions.save(context)
    }

    /// Einträge für den Bereich „Arbeit“.
    @MainActor
    private static func insertWork(into context: ModelContext) {
        let calendar = AppFormat.calendar
        let today = calendar.noon(of: .now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }

        func list(_ name: String, _ hex: String, _ symbol: String, _ order: Int) -> ItemCategory {
            let created = ItemCategory(name: name, colorHex: hex, symbolName: symbol, sortOrder: order, spaceRaw: Workspace.work.rawValue)
            context.insert(created)
            return created
        }
        let projects = list(L("Projekte", "Projects"), "#2A7AB8", "folder.fill", 10)
        let office = list(L("Büro", "Office"), "#B4690E", "building.2.fill", 11)

        func add(_ title: String, _ schedule: ItemSchedule, _ symbol: String, _ list: ItemCategory, _ details: EntryDetails = EntryDetails()) {
            let item = CountdownItem(title: title, schedule: schedule, symbolName: symbol)
            item.details = details
            context.insert(item)
            item.category = list
        }
        add(L("Reisekosten einreichen", "Submit travel expenses"), ItemSchedule(kind: .task, dueDate: day(-2)), "eurosign.circle.fill", office)
        add(L("Angebot abschicken", "Send the proposal"), ItemSchedule(kind: .task, dueDate: today), "paperplane.fill", projects, EntryDetails(priority: .high))
        add(L("Teamrunde", "Team meeting"),
            ItemSchedule(kind: .event, dueDate: calendar.date(on: day(1), hour: 10, minute: 0), isAllDay: false,
                         rule: RepeatRule(mode: .fixed, interval: 1, unit: .week)),
            "person.2.fill", office, EntryDetails(durationMinutes: 60))
        add(L("Kundentermin", "Client meeting"),
            ItemSchedule(kind: .event, dueDate: calendar.date(on: day(4), hour: 14, minute: 30), isAllDay: false),
            "briefcase.fill", projects, EntryDetails(location: L("Hauptbahnhof", "Central Station"), durationMinutes: 90))
        add(L("Präsentation fertig stellen", "Finish the presentation"), ItemSchedule(kind: .task, dueDate: day(6)), "doc.text.fill", projects)
        add(L("Quartalsbericht abgeben", "Hand in the quarterly report"), ItemSchedule(kind: .task, dueDate: day(16)), "chart.bar.fill", office)
        add(L("Ablage aufräumen", "Tidy up the files"), .unscheduled(kind: .task, createdAt: .now), "archivebox.fill", office)
        ItemActions.save(context)
    }
}
#endif
