import XCTest
@testable import RestzeitCore

/// Neues aus Version 1.1: Einträge ohne Termin, Zusatzfelder, Übersicht, Belohnungen, Sprache, Posteingang.
final class Version11Tests: XCTestCase {
    typealias T = TestSupport
    let cal = TestSupport.calendar
    let now = TestSupport.date(2026, 12, 22, 10)

    override func tearDown() {
        L10n.language = .de
        super.tearDown()
    }

    // MARK: Ohne Termin

    func testTaskWithoutDate() {
        let task = ItemSchedule.unscheduled(createdAt: now)
        XCTAssertEqual(task.state(now: now, calendar: cal), .unscheduled)
        XCTAssertTrue(task.isActive(now: now, calendar: cal))
        XCTAssertEqual(Countdown.phrase(for: task, now: now, calendar: cal), "Ohne Termin")
        XCTAssertEqual(Countdown.badge(for: task, now: now, calendar: cal), CountdownBadgeText(value: "-", unit: ""))
        XCTAssertNil(task.progress(now: now, calendar: cal))
        XCTAssertNil(Countdown.breakdown(for: task, now: now, calendar: cal))
        XCTAssertTrue(task.upcomingDates(count: 3, now: now, calendar: cal).isEmpty)
        let month = DateInterval(start: T.date(2026, 12, 1, 0), end: T.date(2026, 12, 31, 23))
        XCTAssertTrue(task.occurrences(in: month, now: now, calendar: cal).isEmpty)

        let outcome = task.completing(at: now, calendar: cal)
        XCTAssertTrue(outcome.updated.isCompleted)
        XCTAssertEqual(outcome.daysLate, 0)
        XCTAssertEqual(outcome.dueDateAtCompletion, now)

        let dated = task.postponed(to: T.date(2026, 12, 24, 8), calendar: cal)
        XCTAssertEqual(dated.state(now: now, calendar: cal), .upcoming, "bekommt durch Verschieben einen Termin")
        XCTAssertEqual(ItemSchedule(kind: .task, dueDate: now, rule: RepeatRule(mode: .fixed), hasDueDate: false).rule, .once)
    }

    func testReminderPlannerSkipsEntriesWithoutDate() {
        let item = ReminderInputItem(id: UUID(), title: "Lampe aussuchen", schedule: .unscheduled(createdAt: now), offsetsMinutes: [0, 1440])
        let settings = ReminderSettings(overdueNudges: true, dailySummary: true)
        XCTAssertTrue(ReminderPlanner.plan(items: [item], settings: settings, now: now, calendar: cal).isEmpty)
    }

    func testStatisticsCountEntriesWithoutDateButDoNotRateThem() {
        let open = StatsItem(id: UUID(), title: "A", categoryID: nil, schedule: .unscheduled(createdAt: now), completions: [])
        let done = StatsItem(id: UUID(), title: "B", categoryID: nil, schedule: .unscheduled(createdAt: now), completions: [
            StatsCompletion(completedAt: now, dueDate: now, hadDueDate: false),
            StatsCompletion(completedAt: now, dueDate: T.date(2026, 12, 20))
        ])
        let summary = StatisticsEngine.summary(items: [open, done], now: now, calendar: cal)
        XCTAssertEqual(summary.openTasks, 2)
        XCTAssertEqual(summary.unscheduledTasks, 2)
        XCTAssertEqual(summary.completedLast30Days, 2)
        XCTAssertEqual(summary.ratedCompletions, 1)
        XCTAssertEqual(summary.onTimeRate, 0)
    }

    func testOldScheduleDataStillLoads() throws {
        var data = try JSONEncoder().encode(ItemSchedule(kind: .task, dueDate: now))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "hasDueDate")
        data = try JSONSerialization.data(withJSONObject: object)
        XCTAssertTrue(try JSONDecoder().decode(ItemSchedule.self, from: data).hasDueDate)
    }

    // MARK: Zusatzfelder & Sicherung

    func testChecklistStorage() {
        let entries = [ChecklistEntry(text: "Zelt"), ChecklistEntry(text: "Kocher\n+ Gas", isDone: true), ChecklistEntry(text: "  ")]
        let raw = Checklist.encode(entries)
        XCTAssertEqual(raw, "[ ] Zelt\n[x] Kocher + Gas")
        XCTAssertEqual(Checklist.decode(raw), [ChecklistEntry(text: "Zelt"), ChecklistEntry(text: "Kocher + Gas", isDone: true)])
        XCTAssertEqual(Checklist.reset(raw), "[ ] Zelt\n[ ] Kocher + Gas")
        XCTAssertEqual(Checklist.decode("ohne Kästchen").first?.isDone, false)
    }

    func testBackupKeepsNewFieldsAndReadsVersion1() throws {
        let details = EntryDetails(location: "Musterweg 3", link: "https://example.com", contact: "030 1234567", priority: .high,
                                   durationMinutes: 90, checklist: "[ ] A", space: "work", points: 25)
        let item = ItemRecord(id: UUID(), title: "Übergabe", notes: "", schedule: .unscheduled(createdAt: now), isPinned: false, symbolName: "key.fill",
                              colorHex: nil, reminderOffsets: [], categoryID: nil, updatedAt: now, sourceIdentifier: nil, sourceName: nil,
                              completions: [], details: details)
        let archive = BackupArchive(
            exportedAt: now, appVersion: "1.1 (2)",
            categories: [CategoryRecord(id: UUID(), name: "Büro", colorHex: "#1C5D69", symbolName: "briefcase.fill", sortOrder: 0, space: "work")],
            items: [item],
            rewards: [RewardRecord(name: "Kinoabend", cost: 150, symbolName: "film", createdAt: now)],
            points: [PointRecord(date: now, amount: 15, title: "Übergabe", kind: .task)]
        )
        XCTAssertEqual(try BackupArchive.decode(from: archive.encoded()), archive)

        let version1 = """
        {"formatVersion":1,"items":[{"title":"Alt","dueDate":"2026-12-24T12:00:00Z","kind":"task"}],"categories":[{"name":"Auto"}]}
        """
        let decoded = try BackupArchive.decode(from: Data(version1.utf8))
        XCTAssertTrue(decoded.items[0].hasDueDate)
        XCTAssertTrue(decoded.items[0].details.isEmpty)
        XCTAssertEqual(decoded.categories[0].space, "")
        XCTAssertTrue(decoded.rewards.isEmpty)
    }

    func testWorkspaces() {
        XCTAssertTrue(Workspace.personal.contains(""))
        XCTAssertFalse(Workspace.work.contains(""))
        XCTAssertTrue(Workspace.work.contains("work"))
        XCTAssertTrue(Workspace.work.contains("both"))
        XCTAssertTrue(Workspace.personal.contains("both"))
    }

    func testPriorityMapping() {
        XCTAssertEqual(ItemPriority(eventKitValue: 1), .high)
        XCTAssertEqual(ItemPriority(eventKitValue: 5), .medium)
        XCTAssertEqual(ItemPriority(eventKitValue: 9), .low)
        XCTAssertEqual(ItemPriority(eventKitValue: 0), .none)
        for priority in ItemPriority.allCases { XCTAssertEqual(ItemPriority(eventKitValue: priority.eventKitValue), priority) }
    }

    // MARK: Übersicht

    private func entry(_ title: String, _ schedule: ItemSchedule, pinned: Bool = false) -> OverviewEntry {
        OverviewEntry(id: UUID(), title: title, schedule: schedule, isPinned: pinned)
    }

    func testOverviewKeepsFreshEntriesOnTop() {
        let late = entry("Filter", ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 19)))
        let soon = entry("Konzert", ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 31)))
        let far = entry("Urlaub", ItemSchedule(kind: .event, dueDate: T.date(2027, 6, 1)))
        let idea = entry("Lampe", .unscheduled(createdAt: now))
        let pinned = entry("Steuer", ItemSchedule(kind: .task, dueDate: T.date(2027, 7, 31)), pinned: true)
        let all = [far, idea, late, soon, pinned]

        let calm = OverviewPlanner.groups(all, now: now, calendar: cal, showCompleted: false)
        XCTAssertEqual(calm.map(\.kind), [.pinned, .overdue, .unscheduled, .month, .later])
        let fresh = OverviewPlanner.groups(all, fresh: [far.id, idea.id], now: now, calendar: cal, showCompleted: false)
        XCTAssertEqual(fresh.map(\.kind), [.fresh, .pinned, .overdue, .month])
        XCTAssertEqual(fresh[0].ids, [idea.id, far.id], "zuletzt Angelegtes zuerst")

        XCTAssertEqual(OverviewPlanner.flat(all, now: now, calendar: cal, showCompleted: false),
                       [late.id, idea.id, soon.id, far.id, pinned.id], "ohne Termin gleich nach Fälligem, vor allem Kommenden")
        XCTAssertEqual(OverviewPlanner.flat(all, fresh: [far.id], now: now, calendar: cal, showCompleted: false).first, far.id)
    }

    /// Aufgaben ohne Termin dürfen unter vielen Kalenderterminen nicht verschwinden.
    func testUndatedTasksStayVisible() {
        let today = entry("Heute", ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 22)))
        let events = (1...60).map { entry("Termin \($0)", ItemSchedule(kind: .event, dueDate: T.date(2027, 1, 1 + $0 % 28))) }
        func idea(_ title: String, _ day: Int, _ priority: ItemPriority = .none) -> OverviewEntry {
            OverviewEntry(id: UUID(), title: title, schedule: .unscheduled(createdAt: T.date(2026, 12, day)), isPinned: false, priority: priority)
        }
        let old = idea("Alt", 1), new = idea("Neu", 20), urgent = idea("Wichtig", 5, .high), low = idea("Niedrig", 21, .low)
        let all = events + [old, new, urgent, low, today]

        let groups = OverviewPlanner.groups(all, now: now, calendar: cal, showCompleted: false)
        XCTAssertEqual(groups.prefix(2).map(\.kind), [.today, .unscheduled])
        XCTAssertEqual(groups[1].ids, [urgent.id, low.id, new.id, old.id], "Wichtiges zuerst, dann das Neueste")
        XCTAssertFalse(groups[1].isCollapsible)
        XCTAssertEqual(OverviewPlanner.flat(all, now: now, calendar: cal, showCompleted: false).prefix(5),
                       [today.id, urgent.id, low.id, new.id, old.id])

        // Fünf Zeilen passen noch, ab sechs bleiben vier stehen.
        let many = OverviewPlanner.groups(all + [idea("5", 2)], now: now, calendar: cal, showCompleted: false)[1]
        XCTAssertEqual(many.visibleIDs(isExpanded: false).count, 5)
        XCTAssertEqual(many.hiddenCount, 0)
        let more = OverviewPlanner.groups(all + [idea("5", 2), idea("6", 3)], now: now, calendar: cal, showCompleted: false)[1]
        XCTAssertTrue(more.isCollapsible)
        XCTAssertEqual(more.visibleIDs(isExpanded: false), Array(more.ids.prefix(4)))
        XCTAssertEqual(more.hiddenCount, 2)
        XCTAssertEqual(more.visibleIDs(isExpanded: true), more.ids)
    }

    /// Viele Kalendertermine füllen nicht die ganze Übersicht, Nahes bleibt aber vollständig.
    func testLongSectionsFold() {
        let ids = (0..<60).map { _ in UUID() }
        for kind in [OverviewSectionKind.month, .later] {
            let long = OverviewGroup(kind: kind, ids: ids)
            XCTAssertEqual(long.visibleIDs(isExpanded: false), Array(ids.prefix(5)))
            XCTAssertEqual(long.hiddenCount, 55)
            XCTAssertEqual(long.visibleIDs(isExpanded: true), ids)
            let short = OverviewGroup(kind: kind, ids: Array(ids.prefix(8)))
            XCTAssertFalse(short.isCollapsible, "für drei weitere lohnt es sich nicht")
            XCTAssertEqual(short.visibleIDs(isExpanded: false).count, 8)
        }
        for kind in [OverviewSectionKind.fresh, .pinned, .overdue, .today, .tomorrow, .week] {
            XCTAssertEqual(OverviewGroup(kind: kind, ids: ids).visibleIDs(isExpanded: false), ids)
        }
        XCTAssertEqual(ListFold.long.visible(of: ids).count, 5)
        XCTAssertEqual(ListFold.long.hiddenCount(of: 9), 4)
        XCTAssertEqual(ListFold.long.hiddenCount(of: 8), 0)
    }

    func testHiddenLists() {
        let work = UUID(), birthdays = UUID()
        var hidden = HiddenLists()
        XCTAssertTrue(hidden.isEmpty)
        hidden.set(birthdays, hidden: true)
        hidden.set(nil, hidden: true)
        XCTAssertTrue(hidden.contains(birthdays))
        XCTAssertTrue(hidden.contains(nil), "ohne Liste")
        XCTAssertFalse(hidden.contains(work))
        XCTAssertEqual(HiddenLists(raw: hidden.raw), hidden)
        hidden.set(nil, hidden: false)
        hidden.set(birthdays, hidden: false)
        XCTAssertTrue(hidden.isEmpty)
        XCTAssertEqual(hidden.raw, "")

        // Feiertage und Geburtstage haben keine Liste in der App, nur eine Kennung in iOS.
        var calendars = HiddenLists()
        calendars.set(calendar: "feiertage", hidden: true)
        XCTAssertTrue(HiddenLists(raw: calendars.raw).contains(calendar: "feiertage"))
        XCTAssertFalse(calendars.contains(calendar: "geburtstage"))
        calendars.set(calendar: "feiertage", hidden: false)
        XCTAssertTrue(calendars.isEmpty)

        // Widgets folgen der Übersicht, außer jemand hat die Liste für das Widget gewählt.
        func item(_ title: String, _ list: UUID?) -> WidgetItem {
            WidgetItem(id: UUID(), title: title, symbolName: "star", colorHex: "#5042CE", categoryID: list, isPinned: false,
                       schedule: ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 28)))
        }
        hidden.set(birthdays, hidden: true)
        let snapshot = WidgetSnapshot(
            generatedAt: now, countdownStyle: .days, items: [item("Besprechung", work), item("Anna", birthdays), item("Lose", nil)],
            categories: [], hiddenLists: hidden.raw
        )
        XCTAssertEqual(snapshot.upcoming(now: now, calendar: cal).map(\.title).sorted(), ["Besprechung", "Lose"])
        XCTAssertEqual(snapshot.upcoming(now: now, calendar: cal, categoryID: birthdays).map(\.title), ["Anna"])
        XCTAssertEqual(snapshot.visibleItems.count, 2)
    }

    /// Ausgeblendetes erinnert weiter, steht aber nicht in der Tagesübersicht.
    func testHiddenListsInDailySummary() {
        let settings = ReminderSettings(dailySummary: true, summaryHour: 8)
        func input(_ title: String, hidden: Bool) -> ReminderInputItem {
            ReminderInputItem(id: UUID(), title: title, schedule: ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 24)),
                              offsetsMinutes: [0], isHidden: hidden)
        }
        let plan = ReminderPlanner.plan(items: [input("Sichtbar", hidden: false), input("Versteckt", hidden: true)],
                                        settings: settings, now: now, calendar: cal)
        XCTAssertEqual(plan.filter { $0.kind == .reminder }.count, 2)
        XCTAssertEqual(plan.filter { $0.kind == .summary }.map(\.body), ["Heute: Sichtbar"])
    }

    func testOverviewCompletedAndCounts() {
        var doneSchedule = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 1), isCompleted: true, completedAt: now)
        let done = entry("Erledigt", doneSchedule)
        doneSchedule.completedAt = T.date(2026, 12, 2)
        let older = entry("Älter", doneSchedule)
        let today = entry("Heute", ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 22)))
        let past = entry("Vorbei", ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 1)))
        let all = [older, past, today, done, entry("Idee", .unscheduled(createdAt: now))]
        XCTAssertEqual(OverviewPlanner.flat(all, now: now, calendar: cal, showCompleted: true).suffix(2), [done.id, older.id])
        XCTAssertFalse(OverviewPlanner.flat(all, now: now, calendar: cal, showCompleted: false).contains(done.id))
        let counts = OverviewPlanner.counts(all, now: now, calendar: cal)
        XCTAssertEqual(counts.today, 1)
        XCTAssertEqual(counts.unscheduled, 1)
        XCTAssertEqual(counts.active, 2)
        XCTAssertEqual(counts.completed, 2)
    }

    /// Die Zahl „In 7 Tagen“ und die Seite dahinter müssen dasselbe meinen.
    func testComingWeekMatchesItsCount() {
        let days = [19, 22, 23, 29, 30]
        let done = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 24), isCompleted: true, completedAt: now)
        let all = days.map { entry("Tag \($0)", ItemSchedule(kind: $0.isMultiple(of: 2) ? .event : .task, dueDate: T.date(2026, 12, $0))) }
            + [entry("Idee", .unscheduled(createdAt: now)), entry("Erledigt", done)]
        let coming = all.filter { $0.schedule.isComingWeek(now: now, calendar: cal) }
        XCTAssertEqual(coming.map(\.title), ["Tag 23", "Tag 29"])
        XCTAssertEqual(OverviewPlanner.counts(all, now: now, calendar: cal).week, coming.count)
    }

    func testRemainingShare() {
        func share(_ day: Int, month: Int = 12) -> Double {
            Countdown.remainingShare(for: ItemSchedule(kind: .task, dueDate: T.date(2026, month, day)), now: now, calendar: cal)
        }
        XCTAssertEqual(share(31), 0.3, accuracy: 0.001)
        XCTAssertEqual(share(22), 0)
        XCTAssertEqual(share(19), 0)
        XCTAssertEqual(Countdown.remainingShare(for: ItemSchedule(kind: .event, dueDate: T.date(2027, 6, 1)), now: now, calendar: cal), 1)
    }

    // MARK: Belohnungen

    func testPointsAndStreaks() {
        let rules = RewardRules(basePoints: 10, onTimeBonus: 5, streakLength: 3, streakBonus: 30)
        XCTAssertEqual(RewardEngine.points(rules: rules, itemPoints: 0, daysLate: 0), 15)
        XCTAssertEqual(RewardEngine.points(rules: rules, itemPoints: 0, daysLate: 2), 10)
        XCTAssertEqual(RewardEngine.points(rules: rules, itemPoints: 40, daysLate: 0), 45)

        let days = [20, 21].map { T.date(2026, 12, $0, 18) }
        XCTAssertEqual(RewardEngine.streak(completions: days, now: now, calendar: cal), 2, "gestern zählt noch")
        XCTAssertTrue(RewardEngine.earnsStreakBonus(rules: rules, earlierCompletions: days, completedAt: now, calendar: cal))
        XCTAssertFalse(RewardEngine.earnsStreakBonus(rules: rules, earlierCompletions: days + [T.date(2026, 12, 22, 8)], completedAt: now, calendar: cal))
        XCTAssertEqual(RewardEngine.streak(completions: [T.date(2026, 12, 18)], now: now, calendar: cal), 0)

        XCTAssertEqual(RewardEngine.nextGoal(costs: [50, 100, 150, 400], balance: 120), 150)
        XCTAssertEqual(RewardEngine.nextGoal(costs: [50, 100], balance: 120), 100)
        XCTAssertNil(RewardEngine.nextGoal(costs: [], balance: 5))
        XCTAssertEqual(RewardRules.decode(rules.encoded), rules)
        XCTAssertEqual(RewardRules.decode(""), RewardRules())
    }

    // MARK: Sprache

    func testEnglishTexts() {
        L10n.language = .en
        let task = ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 31))
        XCTAssertEqual(Countdown.phrase(for: task, now: now, calendar: cal), "In 9 days")
        XCTAssertEqual(Countdown.phrase(for: ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 19)), now: now, calendar: cal), "3 days overdue")
        XCTAssertEqual(Countdown.phrase(for: ItemSchedule(kind: .task, dueDate: T.date(2028, 1, 26)), now: now, calendar: cal, style: .detailed),
                       "In 1 year, 1 month and 4 days")
        XCTAssertEqual(AppText.ruleDescription(RepeatRule(mode: .afterCompletion, interval: 6, unit: .week)), "6 weeks after completion")
        XCTAssertEqual(AppText.weeksAndDays(totalDays: 65), "9 weeks and 2 days")
        XCTAssertEqual(OverviewSectionKind.fresh.title, "Just added")
    }

    func testLanguageChoice() {
        XCTAssertEqual(AppLanguage.best(for: ["en-GB", "de-DE"]), .en)
        XCTAssertEqual(AppLanguage.best(for: ["fr-FR", "de-DE"]), .de)
        XCTAssertEqual(AppLanguage.best(for: ["fr-FR"]), .de)
    }

    // MARK: Posteingang & Widget

    func testInboxShowsUpInWidgets() throws {
        let parsed = SmartParser.quick("Morgen 9 Uhr Paket abholen", now: now, calendar: cal)
        let inbox = InboxEntry(createdAt: now, parsed: parsed)
        XCTAssertEqual(InboxEntry.decode(try InboxEntry.encode([inbox])), [inbox])
        let snapshot = WidgetSnapshot.empty.adding([inbox])
        XCTAssertEqual(snapshot.items.map(\.title), ["Paket abholen"])
        XCTAssertEqual(snapshot.adding([inbox]).items.count, 1, "nicht doppelt")
    }

    func testRunningTime() throws {
        let due = T.date(2026, 12, 31, 20)
        let split = try XCTUnwrap(RunningTimePlanner.split(now: now, due: due))
        XCTAssertEqual(split.days, 9)
        XCTAssertEqual(split.dayEnd, T.date(2026, 12, 22, 20))
        XCTAssertNil(RunningTimePlanner.split(now: due, due: now))

        let dates = RunningTimePlanner.refreshDates(now: now, due: due, calendar: cal, days: 2)
        XCTAssertEqual(dates.first, now)
        XCTAssertEqual(dates, dates.sorted())
        let change = T.date(2026, 12, 22, 20).addingTimeInterval(1)
        XCTAssertTrue(dates.contains(change))
        XCTAssertEqual(RunningTimePlanner.split(now: change, due: due)?.days, 8)
        XCTAssertTrue(dates.allSatisfy { $0 <= now.addingTimeInterval(2 * 86_400 + 1) })
        XCTAssertTrue(dates.contains(T.date(2026, 12, 23, 0).addingTimeInterval(1)), "Mitternacht: neues Datum")
        XCTAssertEqual(dates.count, 5, "jetzt, zwei Tageswechsel, zweimal Mitternacht")
        // Am letzten Tag wechselt jede Stunde ein Strich, und die Zeitachse endet mit dem Termin.
        let soon = now.addingTimeInterval(3 * 3600 + 600)
        XCTAssertEqual(RunningTimePlanner.refreshDates(now: now, due: soon, calendar: cal),
                       [now] + [600, 4200, 7800, 11_400].map { now.addingTimeInterval($0 + 1) })
        XCTAssertEqual(RunningTimePlanner.refreshDates(now: now, due: now, calendar: cal), [now])
    }

    func testTimeScale() {
        let day: TimeInterval = 86_400
        // Ein Strich je Tag; der angebrochene zählt mit.
        XCTAssertEqual(TimeScale(remaining: 12.4 * day, elapsed: 27 * day, limit: 60), TimeScale(unit: .day, count: 40, remaining: 13))
        XCTAssertEqual(TimeScale(remaining: 12 * day, elapsed: 27 * day, limit: 60), TimeScale(unit: .day, count: 39, remaining: 12))
        // Zu wenig Platz: Der Anfang fällt weg, der Rest bleibt vollständig.
        XCTAssertEqual(TimeScale(remaining: 12 * day, elapsed: 300 * day, limit: 36), TimeScale(unit: .day, count: 36, remaining: 12))
        // Gerade erst angelegt: trotzdem eine lesbare Skala.
        XCTAssertEqual(TimeScale(remaining: 2 * day, elapsed: 60, limit: 36), TimeScale(unit: .day, count: 14, remaining: 2))
        XCTAssertEqual(TimeScale(remaining: day, elapsed: 5 * day, limit: 36, usesHours: false), TimeScale(unit: .day, count: 14, remaining: 1))
        // Letzter Tag in Stunden, lange Wartezeiten in Wochen und Monaten.
        XCTAssertEqual(TimeScale(remaining: 8.7 * 3600, elapsed: 30 * day, limit: 36), TimeScale(unit: .hour, count: 24, remaining: 9))
        XCTAssertEqual(TimeScale(remaining: 100 * day, elapsed: 10 * day, limit: 36), TimeScale(unit: .week, count: 17, remaining: 15))
        XCTAssertEqual(TimeScale(remaining: 700 * day, elapsed: 0, limit: 36), TimeScale(unit: .month, count: 23, remaining: 23))
        XCTAssertEqual(TimeScale(remaining: 9000 * day, elapsed: 0, limit: 36), TimeScale(unit: .month, count: 36, remaining: 36))
        XCTAssertEqual(TimeScale(remaining: -5 * day, elapsed: 20 * day, limit: 36).remaining, 0)
        XCTAssertTrue(TimeScale(unit: .day, count: 14, remaining: 2).isMajor(7))
        XCTAssertFalse(TimeScale(unit: .day, count: 14, remaining: 2).isMajor(6))
        // Ganztägiges Ereignis am 3. Januar: Die Zeit endet um Mitternacht davor.
        let event = ItemSchedule(kind: .event, dueDate: T.date(2027, 1, 3, 12), createdAt: T.date(2026, 11, 25, 9))
        XCTAssertEqual(RunningTimePlanner.scale(for: event, now: T.date(2026, 12, 22, 15), calendar: cal, limit: 60), TimeScale(unit: .day, count: 40, remaining: 12))
        // Jährliche Aufgabe: Es zählt das laufende Jahr, nicht das Anlegen.
        let yearly = ItemSchedule(kind: .task, dueDate: T.date(2027, 1, 3, 12), rule: RepeatRule(mode: .fixed, interval: 1, unit: .year), createdAt: T.date(2026, 12, 20))
        XCTAssertEqual(yearly.intervalStart(now: now, calendar: cal), T.date(2026, 1, 3, 12))
    }

    func testTimeGrid() {
        func grid(_ due: Date, created: Date = T.date(2026, 11, 25), at date: Date? = nil) -> TimeGrid {
            TimeGrid(due: due, created: created, now: date ?? now, calendar: cal)
        }
        func count(_ grid: TimeGrid, _ state: TimeGrid.State) -> Int { grid.rows.joined().filter { $0.state == state }.count }
        // Dienstag, 22. Dezember bis Sonntag, 3. Januar: Die letzte Zeile endet mit dem Termin.
        let holiday = grid(T.date(2027, 1, 3, 12))
        XCTAssertEqual(holiday.unit, .day)
        XCTAssertEqual(holiday.rows.map(\.count), Array(repeating: 7, count: 6))
        XCTAssertEqual(holiday.rows[5].map(\.day), [28, 29, 30, 31, 1, 2, 3])
        XCTAssertEqual(holiday.rows[5][6].state, .due)
        XCTAssertEqual(holiday.rows[4].map(\.state), [.past, .now, .ahead, .ahead, .ahead, .ahead, .ahead])
        XCTAssertEqual(count(holiday, .ahead), 11)
        XCTAssertEqual(holiday.rows[0].prefix(3).map(\.state), [.outside, .outside, .past], "angelegt am Mittwoch, 25. November")
        // Termin mitten in der Woche: Der Rest der Zeile liegt dahinter.
        XCTAssertEqual(grid(T.date(2026, 12, 24, 18)).rows[5].map(\.state), [.past, .now, .ahead, .due, .outside, .outside, .outside])
        XCTAssertEqual(count(grid(now), .now), 0, "heute ist der Termin")
        // Weiter weg: Wochen, dann Monate.
        let summer = grid(T.date(2027, 7, 1, 12))
        XCTAssertEqual(summer.unit, .week)
        XCTAssertEqual(summer.rows.map(\.count), Array(repeating: 13, count: 6))
        XCTAssertEqual(count(summer, .ahead), 26)
        XCTAssertEqual(count(summer, .now), 1)
        XCTAssertEqual(count(summer, .past), 3)
        XCTAssertNil(summer.rows[0][0].day)
        XCTAssertEqual(grid(T.date(2030, 7, 1, 12)).unit, .month)
        XCTAssertEqual(grid(T.date(2060, 7, 1, 12)).rows.joined().filter { $0.state == .due }.count, 1)
    }

    func testRunningTimeTarget() {
        let day = T.date(2027, 1, 3, 12)
        let event = ItemSchedule(kind: .event, dueDate: day)
        let task = ItemSchedule(kind: .task, dueDate: day)
        let timed = ItemSchedule(kind: .event, dueDate: T.date(2027, 1, 3, 18, 20), isAllDay: false)
        XCTAssertEqual(RunningTimePlanner.target(for: event, now: now, calendar: T.calendar), T.date(2027, 1, 3, 0))
        XCTAssertEqual(RunningTimePlanner.target(for: task, now: now, calendar: T.calendar), T.date(2027, 1, 4, 0))
        XCTAssertEqual(RunningTimePlanner.target(for: timed, now: now, calendar: T.calendar), T.date(2027, 1, 3, 18, 20))
        XCTAssertNil(RunningTimePlanner.target(for: .unscheduled(), now: now, calendar: T.calendar))
    }

    func testRunningTimeDefaultItem() {
        func item(_ title: String, _ schedule: ItemSchedule, pinned: Bool = false) -> WidgetItem {
            WidgetItem(id: UUID(), title: title, symbolName: "star", colorHex: "#5042CE", categoryID: nil, isPinned: pinned, schedule: schedule)
        }
        let overdue = item("Überfällig", ItemSchedule(kind: .task, dueDate: T.date(2026, 12, 1, 12)), pinned: true)
        let open = item("Ohne Termin", .unscheduled(createdAt: now), pinned: true)
        let next = item("Nächster", ItemSchedule(kind: .event, dueDate: T.date(2026, 12, 24, 12)))
        let pinned = item("Urlaub", ItemSchedule(kind: .event, dueDate: T.date(2027, 1, 3, 12)), pinned: true)
        func snapshot(_ items: [WidgetItem]) -> WidgetSnapshot {
            WidgetSnapshot(generatedAt: now, countdownStyle: .days, items: items, categories: [])
        }
        XCTAssertEqual(RunningTimePlanner.defaultItem(in: snapshot([overdue, open, next, pinned]), now: now, calendar: T.calendar)?.title, "Urlaub")
        XCTAssertEqual(RunningTimePlanner.defaultItem(in: snapshot([overdue, open, next]), now: now, calendar: T.calendar)?.title, "Nächster")
        XCTAssertNil(RunningTimePlanner.defaultItem(in: snapshot([overdue, open]), now: now, calendar: T.calendar))
    }

    func testWidgetGroupsFitTheirHeight() {
        func item(_ day: Int?, _ kind: ItemKind = .task) -> WidgetItem {
            let schedule = day.map { ItemSchedule(kind: kind, dueDate: T.calendar.date(byAdding: .day, value: $0, to: now)!) } ?? .unscheduled(createdAt: now)
            return WidgetItem(id: UUID(), title: "\(day ?? 0)", symbolName: "star", colorHex: "#5042CE", categoryID: nil, isPinned: false, schedule: schedule)
        }
        let items = [item(-3), item(0), item(0), item(2), item(7), item(8), item(30), item(nil)]
        let groups = WidgetListPlanner.groups(items, now: now, calendar: T.calendar)
        XCTAssertEqual(groups.map(\.kind), [.overdue, .today, .unscheduled, .week, .later])
        XCTAssertEqual(groups.map(\.items.count), [1, 2, 1, 2, 2])
        XCTAssertEqual(WidgetListPlanner.groups([item(-3, .event)], now: now, calendar: T.calendar), [])

        // Alles passt: 5 × 24 + 8 × 25 = 320
        XCTAssertEqual(WidgetListPlanner.fitting(groups, height: 320, header: 24, row: 25), groups)
        // Weniger Platz: Die letzte Gruppe wird gekürzt, keine Überschrift ohne Zeile.
        let short = WidgetListPlanner.fitting(groups, height: 230, header: 24, row: 25)
        XCTAssertEqual(short.map(\.items.count), [1, 2, 1, 1])
        let shorter = WidgetListPlanner.fitting(groups, height: 200, header: 24, row: 25)
        XCTAssertEqual(shorter.map(\.items.count), [1, 2, 1])
        XCTAssertEqual(WidgetListPlanner.fitting(groups, height: 40, header: 24, row: 25), [])

        // Auch bei vielen Terminen ist eine Aufgabe ohne Termin dabei, die übrigen folgen am Ende.
        func open(_ title: String, _ day: Int, _ priority: ItemPriority = .none) -> WidgetItem {
            WidgetItem(id: UUID(), title: title, symbolName: "star", colorHex: "#5042CE", categoryID: nil, isPinned: false,
                       schedule: .unscheduled(createdAt: T.date(2026, 12, day)), priority: priority)
        }
        let mixed = [item(-3), item(0), item(2), item(30), open("alt", 1), open("neu", 20), open("wichtig", 3, .high)]
        let arranged = WidgetListPlanner.arranged(mixed, now: now, calendar: T.calendar, undated: 1)
        XCTAssertEqual(arranged.map(\.title), ["-3", "0", "wichtig", "2", "30", "neu", "alt"])
        let limited = WidgetListPlanner.groups(arranged, now: now, calendar: T.calendar, undated: 2)
        XCTAssertEqual(limited.map(\.kind), [.overdue, .today, .unscheduled, .week, .later])
        XCTAssertEqual(limited[2].items.map(\.title), ["wichtig", "neu"])
    }

    /// Schnappschüsse aus der vorigen Version kennen keine Priorität.
    func testWidgetItemPrioritySurvivesOldSnapshots() throws {
        let item = WidgetItem(id: UUID(), title: "Test", symbolName: "star", colorHex: "#5042CE", categoryID: nil, isPinned: false,
                              schedule: .unscheduled(createdAt: now), priority: .high)
        let data = try JSONEncoder().encode(item)
        XCTAssertEqual(try JSONDecoder().decode(WidgetItem.self, from: data).priority, .high)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["priorityRaw"] = nil
        let older = try JSONDecoder().decode(WidgetItem.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(older.priority, .none)
        XCTAssertEqual(older.id, item.id)
    }
}
