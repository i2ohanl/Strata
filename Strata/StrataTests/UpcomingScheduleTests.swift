//
//  UpcomingScheduleTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct UpcomingScheduleTests {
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

    private func titles(_ items: [UpcomingSchedule.Item]) -> [String] {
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
        let upcoming = UpcomingSchedule(blocks: [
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
        let upcoming = UpcomingSchedule(blocks: [
            task("Five", "2026-09-28", "17:00"),
            event("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            task("Untimed", "2026-09-28"),
        ], today: today)

        #expect(titles(upcoming.todayItems) == ["Untimed", "Ten", "Five"])
    }

    /// A span that started earlier and runs into today is today's, with no
    /// time; one that ended by midnight is gone, as is a past task.
    @Test func overlapDecidesWhatIsStillUpcoming() {
        let upcoming = UpcomingSchedule(blocks: [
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
        let upcoming = UpcomingSchedule(blocks: [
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
        let items = UpcomingSchedule(blocks: [
            task("Untimed", "2026-09-28"),
            event("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            task("Five", "2026-09-28", "17:00"),
        ], today: today).todayItems
        let rows = UpcomingSchedule.rows(items, on: today)

        #expect(UpcomingSchedule.nowIndex(in: rows, at: time("08:00")) == 1)
        #expect(UpcomingSchedule.nowIndex(in: rows, at: time("10:00")) == 2)
        #expect(UpcomingSchedule.nowIndex(in: rows, at: time("10:30")) == 2)
        #expect(UpcomingSchedule.nowIndex(in: rows, at: time("18:00")) == 3)
    }

    private func titles(_ rows: [UpcomingSchedule.Row]) -> [[String]] {
        rows.map { row in
            switch row {
            case let .single(item): titles([item])
            case let .run(run): titles(run.items)
            }
        }
    }

    /// Overlapping events and clouds share a run, chained through ones in
    /// between, where the first of them was. Touching isn't overlapping,
    /// and tasks stay on their own.
    @Test func gathersOverlappingSpansIntoOneRun() {
        let items = UpcomingSchedule(blocks: [
            cloud("Cloud", "2026-09-28", "01:00", "05:00"),
            event("Ended", "2026-09-28", "01:00", "2026-09-28", "02:00"),
            event("Running", "2026-09-28", "02:40", "2026-09-28", "03:40"),
            task("Task", "2026-09-28", "03:00"),
            event("Chained", "2026-09-28", "04:30", "2026-09-28", "06:00"),
            event("Touching", "2026-09-28", "06:00", "2026-09-28", "07:00"),
        ], today: today).todayItems
        let rows = UpcomingSchedule.rows(items, on: today)

        #expect(titles(rows) == [["Cloud", "Ended", "Running", "Chained"], ["Task"], ["Touching"]])
        #expect(rows.map(\.isRun) == [true, false, true])
        if case let .run(run) = rows[0] {
            #expect(run.minutes == 60..<360)
        } else {
            Issue.record("expected a run")
        }
        // Anything started sits above the line, the run included.
        #expect(UpcomingSchedule.nowIndex(in: rows, at: time("02:55")) == 1)
    }

    /// A span carried over from yesterday is cut to today, and gathers
    /// with what it overlaps there.
    @Test func cutsCarriedOverSpansToTheDay() {
        let items = UpcomingSchedule(blocks: [
            event("Overnight", "2026-09-27", "22:00", "2026-09-28", "02:00"),
            event("Early", "2026-09-28", "01:00", "2026-09-28", "01:30"),
        ], today: today).todayItems
        let rows = UpcomingSchedule.rows(items, on: today)

        #expect(titles(rows) == [["Overnight", "Early"]])
        #expect(items[0].minutes(on: today) == 0..<120)
        #expect(rows[0].time == nil)
    }

    /// A span carried over from yesterday comes before today's untimed
    /// items.
    @Test func putsCarriedOverSpansBeforeUntimedItems() {
        let items = UpcomingSchedule(blocks: [
            task("Untimed task", "2026-09-28"),
            event("Running", "2026-09-27", "20:00", "2026-09-28", "09:00"),
        ], today: today).todayItems

        #expect(titles(items) == ["Running", "Untimed task"])
    }

    /// Length runs start to end across days; an untimed event has its
    /// stored duration; a task has none.
    @Test func measuresEachBlocksLength() throws {
        let unplaced = Block(ownerID: owner, kind: .event(
            .unplaced(startDate: today, durationMinutes: 90), EventContent(title: "Untimed")),
                             updatedAt: Date())
        let upcoming = UpcomingSchedule(blocks: [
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
}

private extension UpcomingSchedule.Row {
    var isRun: Bool {
        if case .run = self { true } else { false }
    }
}
