#if DEBUG
import Foundation
import RestzeitCore
import SwiftData

/// Bilder für den App Store: startet die App mit Beispieldaten gleich auf einer bestimmten Seite.
///
/// Nur in Builds aus Xcode. „Store-Bilder aufnehmen.command“ ruft die App dafür im Simulator mit „-bild <Seite>“ und
/// „-sprache de“ oder „-sprache en“ auf. Die Datenbank liegt dabei nur im Arbeitsspeicher, echte Einträge bleiben unberührt.
enum ScreenshotMode {
    enum Page: String {
        case alles, schreiben, listen, kalender, statistik, eintrag, dunkel, arbeit
    }

    /// `nil` im normalen Betrieb.
    static let page = UserDefaults.standard.string(forKey: "bild").flatMap { Page(rawValue: $0) }

    /// Text im Schreibfeld, damit zu sehen ist, was die App daraus erkennt.
    static var quickEntryText: String? {
        page == .schreiben ? L("Zahnarzt am 12. Januar 10 Uhr in der Kantstraße", "Dentist on January 12 at 10 am on Main Street") : nil
    }

    /// Vor dem ersten Bild: Einführung und Angebote überspringen, Aussehen und Ansicht festlegen.
    static func prepare() {
        guard let page else { return }
        let defaults = AppSettings.defaults
        defaults.set(true, forKey: SettingsKey.hasOnboarded)
        defaults.set(News.version, forKey: SettingsKey.newsSeen)
        defaults.set(true, forKey: SettingsKey.connectOffered)
        defaults.set(UserDefaults.standard.string(forKey: "sprache") ?? LanguageChoice.system.rawValue, forKey: SharedKey.language)
        defaults.set((page == .dunkel ? AppearanceChoice.dark : .light).rawValue, forKey: SettingsKey.appearance)
        defaults.set((page == .listen ? OverviewMode.lists : .all).rawValue, forKey: SettingsKey.startMode)
        defaults.set(page == .arbeit, forKey: SettingsKey.workspacesEnabled)
        defaults.set((page == .arbeit ? Workspace.work : .personal).rawValue, forKey: SettingsKey.workspace)
    }

    /// Sobald die Datenbank offen ist.
    @MainActor
    static func fill(_ context: ModelContext) {
        guard let page else { return }
        SampleData.insert(into: context)
        if page == .arbeit { insertWork(into: context) }
        let router = AppRouter.shared
        switch page {
        case .alles, .listen, .dunkel, .arbeit:
            break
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
