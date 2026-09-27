//
//  UpcomingTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct UpcomingTests {
    private let owner = UUID()
    private let today = CalendarDate("2026-09-28")!
    private let zone = TimeZoneID("Australia/Melbourne")!

    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }
    private func time(_ string: String) -> ClockTime { ClockTime(string)! }

    private func event(_ title: String, _ start: String, _ startTime: String,
                       _ end: String, _ endTime: String) -> Block {
        Block(ownerID: owner, kind: .event(
            .placed(startDate: date(start), startTime: time(startTime),
                    endDate: date(end), endTime: time(endTime), timezone: zone),
            EventContent(title: title)), updatedAt: Date())
    }

    private func task(_ title: String, _ day: String, _ at: String? = nil) -> Block {
        let taskTime: TaskTime = if let at {
            .placed(date: date(day), time: time(at), timezone: zone)
        } else {
            .unplaced(date: date(day))
        }
        return Block(ownerID: owner, kind: .task(taskTime, TaskContent(title: title)), updatedAt: Date())
    }

    private func cloud(_ title: String, _ day: String, _ start: String, _ end: String) -> Block {
        Block(ownerID: owner, kind: .cloud(
            CloudTime(startDate: date(day), startTime: time(start),
                      endDate: date(day), endTime: time(end), timezone: zone),
            CloudContent(title: title)), updatedAt: Date())
    }

    private func titles(_ items: [Upcoming.Item]) -> [String] {
        items.map { item in
            switch item.block.kind {
            case let .event(_, content): content.title
            case let .task(_, content): content.title
            case let .cloud(_, content): content.title
            default: "?"
            }
        }
    }

    /// Today, tomorrow, the seven days after (through today + 8), then later.
    @Test func sortsIntoTheFourGroups() {
        let upcoming = Upcoming(blocks: [
            task("Later", "2026-10-07"),
            event("Today", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            cloud("Tomorrow", "2026-09-29", "13:00", "17:00"),
            task("Day after", "2026-09-30"),
            task("Week end", "2026-10-06", "09:00"),
        ], today: today)

        #expect(titles(upcoming.todayItems) == ["Today"])
        #expect(titles(upcoming.tomorrowItems) == ["Tomorrow"])
        #expect(titles(upcoming.thisWeekItems) == ["Day after", "Week end"])
        #expect(titles(upcoming.laterItems) == ["Later"])
        #expect(upcoming.weekEnd == date("2026-10-06"))
    }

    /// By time within a day, untimed tasks first.
    @Test func ordersByDayThenTimeWithUntimedFirst() {
        let upcoming = Upcoming(blocks: [
            task("Five", "2026-09-28", "17:00"),
            event("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            task("Untimed", "2026-09-28"),
        ], today: today)

        #expect(titles(upcoming.todayItems) == ["Untimed", "Ten", "Five"])
    }

    /// A span that started earlier and runs into today is today's, with no
    /// time; one that ended by midnight is gone, as is a past task.
    @Test func overlapDecidesWhatIsStillUpcoming() {
        let upcoming = Upcoming(blocks: [
            event("Running", "2026-09-26", "10:00", "2026-09-29", "12:00"),
            event("Ended at midnight", "2026-09-27", "20:00", "2026-09-28", "00:00"),
            task("Yesterday", "2026-09-27"),
        ], today: today)

        #expect(titles(upcoming.todayItems) == ["Running"])
        #expect(upcoming.todayItems.first?.time == nil)
        #expect(upcoming.todayItems.first?.isContinuing == true)
        #expect(upcoming.tomorrowItems.isEmpty && upcoming.thisWeekItems.isEmpty)
    }

    /// An untimed event heads its day — above untimed tasks, above
    /// everything timed — and one dated before today is gone.
    @Test func putsUntimedEventsAtTheTopOfTheirDay() {
        func unplaced(_ title: String, _ day: String) -> Block {
            Block(ownerID: owner, kind: .event(
                .unplaced(startDate: date(day), durationMinutes: 30), EventContent(title: title)),
                  updatedAt: Date())
        }
        let upcoming = Upcoming(blocks: [
            event("Timed", "2026-09-28", "09:00", "2026-09-28", "10:00"),
            task("Untimed task", "2026-09-28"),
            unplaced("Untimed event", "2026-09-28"),
            unplaced("Yesterday", "2026-09-27"),
            task("Thursday task", "2026-10-01", "08:00"),
            unplaced("Friday", "2026-10-02"),
        ], today: today)

        #expect(titles(upcoming.todayItems) == ["Untimed event", "Untimed task", "Timed"])
        #expect(titles(upcoming.thisWeekItems) == ["Thursday task", "Friday"])
    }

    /// The line goes above the first thing starting after now — below
    /// untimed items, and below anything already under way.
    @Test func placesNowAboveTheFirstThingStillToStart() {
        let items = Upcoming(blocks: [
            task("Untimed", "2026-09-28"),
            event("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            task("Five", "2026-09-28", "17:00"),
        ], today: today).todayItems

        #expect(Upcoming.nowIndex(in: items, at: time("08:00")) == 1)
        #expect(Upcoming.nowIndex(in: items, at: time("10:00")) == 2)
        #expect(Upcoming.nowIndex(in: items, at: time("10:30")) == 2)
        #expect(Upcoming.nowIndex(in: items, at: time("18:00")) == 3)
    }

    /// A span carried over from yesterday comes before today's untimed
    /// items.
    @Test func putsCarriedOverSpansBeforeUntimedItems() {
        let items = Upcoming(blocks: [
            task("Untimed task", "2026-09-28"),
            event("Running", "2026-09-27", "20:00", "2026-09-28", "09:00"),
        ], today: today).todayItems

        #expect(titles(items) == ["Running", "Untimed task"])
    }

    /// Elapsed runs from 0 at the start to 1 at the end and stays there;
    /// nothing before the start, nor for a task.
    @Test func measuresHowMuchOfABlockHasGoneBy() throws {
        let items = Upcoming(blocks: [
            event("Meeting", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            cloud("Cloud", "2026-09-28", "08:00", "12:00"),
            event("Overnight", "2026-09-27", "22:00", "2026-09-28", "02:00"),
            task("Task", "2026-09-28", "10:00"),
        ], today: today).todayItems
        func elapsed(_ title: String, _ at: String) -> Double? {
            let item = items[titles(items).firstIndex(of: title)!]
            return Upcoming.elapsed(of: item, at: time(at), today: today)
        }

        #expect(elapsed("Meeting", "10:30") == 0.5)
        #expect(elapsed("Meeting", "10:00") == 0)
        #expect(elapsed("Meeting", "09:59") == nil)
        #expect(elapsed("Meeting", "11:00") == 1)
        #expect(elapsed("Meeting", "18:00") == 1)
        #expect(elapsed("Cloud", "11:00") == 0.75)
        // Counted from 22:00 yesterday: three hours into four.
        #expect(elapsed("Overnight", "01:00") == 0.75)
        #expect(elapsed("Task", "10:00") == nil)
    }

    /// Length runs start to end across days; an untimed event has its
    /// stored duration; a task has none.
    @Test func measuresEachBlocksLength() throws {
        let unplaced = Block(ownerID: owner, kind: .event(
            .unplaced(startDate: today, durationMinutes: 90), EventContent(title: "Untimed")),
                             updatedAt: Date())
        let upcoming = Upcoming(blocks: [
            event("Hour", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            event("Overnight", "2026-09-28", "22:00", "2026-09-29", "02:30"),
            unplaced,
            cloud("Cloud", "2026-09-28", "13:00", "17:00"),
            task("Task", "2026-09-28", "12:00"),
        ], today: today)

        let lengths = Dictionary(uniqueKeysWithValues: zip(titles(upcoming.todayItems),
                                                           upcoming.todayItems.map(\.durationMinutes)))
        #expect(lengths["Hour"] == 60)
        #expect(lengths["Overnight"] == 270)
        #expect(lengths["Untimed"] == 90)
        #expect(lengths["Cloud"] == 240)
        #expect(lengths["Task"] == .some(nil))
    }

    /// Half an hour is one task-row and the floor; square root above; flat
    /// past twelve hours.
    @Test func scalesHeightBySquareRootBetweenHalfAnHourAndTwelveHours() {
        #expect(Upcoming.heightScale(minutes: 15) == 1)
        #expect(Upcoming.heightScale(minutes: 30) == 1)
        #expect(Upcoming.heightScale(minutes: 120) == 2)
        #expect(Upcoming.heightScale(minutes: 480) == 4)
        #expect(Upcoming.heightScale(minutes: 720) == Double(24).squareRoot())
        #expect(Upcoming.heightScale(minutes: 1440) == Double(24).squareRoot())
    }
}
