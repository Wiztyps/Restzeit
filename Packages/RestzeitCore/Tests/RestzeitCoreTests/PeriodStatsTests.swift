import XCTest
@testable import RestzeitCore

final class PeriodStatsTests: XCTestCase {
    private let calendar = TestSupport.calendar

    private func item(_ completions: [StatsCompletion]) -> StatsItem {
        StatsItem(
            id: UUID(), title: "Test", categoryID: nil,
            schedule: ItemSchedule(kind: .task, dueDate: date(2026, 12, 30), createdAt: date(2026, 1, 1)),
            completions: completions
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testPeriodComparesWithTheTimeBefore() {
        let now = date(2026, 12, 22)
        let stats = StatisticsEngine.period(.month, items: [item([
            StatsCompletion(completedAt: date(2026, 12, 21), dueDate: date(2026, 12, 21)),
            StatsCompletion(completedAt: date(2026, 12, 20), dueDate: date(2026, 12, 25)),
            StatsCompletion(completedAt: date(2026, 12, 10), dueDate: date(2026, 12, 6)),
            StatsCompletion(completedAt: date(2026, 12, 9), dueDate: date(2026, 12, 9), hadDueDate: false),
            StatsCompletion(completedAt: date(2026, 12, 8), dueDate: date(2026, 12, 8), wasSkipped: true),
            StatsCompletion(completedAt: date(2026, 11, 10), dueDate: date(2026, 11, 8)),
            StatsCompletion(completedAt: date(2026, 11, 9), dueDate: date(2026, 11, 9))
        ])], now: now, calendar: calendar)
        XCTAssertEqual(stats.completed, 4)
        XCTAssertEqual(stats.rated, 3)
        XCTAssertEqual(stats.onTime, 2)
        XCTAssertEqual(stats.averageDelayDays, 4)
        XCTAssertEqual(stats.previousRate, 0.5)
        XCTAssertEqual(stats.change, 17)
        XCTAssertEqual(stats.onTimeStreak, 2)
        XCTAssertEqual(stats.buckets.count, 5)
        XCTAssertEqual(stats.buckets.last?.onTime, 1)
        XCTAssertEqual(stats.buckets.map(\.total).reduce(0, +), 4)
    }

    func testBucketsPerPeriod() {
        let now = date(2026, 12, 22)
        let items = [item([StatsCompletion(completedAt: date(2026, 1, 5), dueDate: date(2026, 1, 5))])]
        XCTAssertEqual(StatisticsEngine.period(.week, items: items, now: now, calendar: calendar).buckets.count, 7)
        let year = StatisticsEngine.period(.year, items: items, now: now, calendar: calendar)
        XCTAssertEqual(year.buckets.count, 12)
        XCTAssertEqual(year.buckets.first?.onTime, 1)
        XCTAssertNil(year.change)
        XCTAssertNil(StatisticsEngine.period(.week, items: items, now: now, calendar: calendar).rate)
    }
}
