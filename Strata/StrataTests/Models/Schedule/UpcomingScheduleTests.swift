//
//  UpcomingScheduleTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct UpcomingScheduleTests {
    private let today = CalendarDate("2026-09-28")!

    /// Today, tomorrow, the seven days after (through today + 8), then later.
    @Test func sortsIntoTheFourGroups() {
        let upcoming = UpcomingSchedule(blocks: [
            taskBlock("Later", "2026-10-07"),
            eventBlock("Today", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            cloudBlock("Tomorrow", "2026-09-29", "13:00", "17:00"),
            taskBlock("Day after", "2026-09-30"),
            taskBlock("Week end", "2026-10-06", "09:00"),
        ], today: today)

        #expect(titles(of: upcoming.todayEntries) == ["Today"])
        #expect(titles(of: upcoming.tomorrowEntries) == ["Tomorrow"])
        #expect(titles(of: upcoming.thisWeekEntries) == ["Day after", "Week end"])
        #expect(titles(of: upcoming.laterEntries) == ["Later"])
        #expect(upcoming.thisWeekLastDay == CalendarDate("2026-10-06"))
    }

    /// By time within a day, untimed tasks first.
    @Test func ordersByDayThenTimeWithUntimedFirst() {
        let upcoming = UpcomingSchedule(blocks: [
            taskBlock("Five", "2026-09-28", "17:00"),
            eventBlock("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            taskBlock("Untimed", "2026-09-28"),
        ], today: today)

        #expect(titles(of: upcoming.todayEntries) == ["Untimed", "Ten", "Five"])
    }

    /// A span that started earlier and runs into today is today's, with no
    /// time; one that ended by midnight is gone, as is a past task.
    @Test func overlapDecidesWhatIsStillUpcoming() {
        let upcoming = UpcomingSchedule(blocks: [
            eventBlock("Running", "2026-09-26", "10:00", "2026-09-29", "12:00"),
            eventBlock("Ended at midnight", "2026-09-27", "20:00", "2026-09-28", "00:00"),
            taskBlock("Yesterday", "2026-09-27"),
        ], today: today)

        #expect(titles(of: upcoming.todayEntries) == ["Running"])
        #expect(upcoming.todayEntries.first?.startTime == nil)
        #expect(upcoming.todayEntries.first?.isCarriedOverFromEarlierDay == true)
        #expect(upcoming.tomorrowEntries.isEmpty && upcoming.thisWeekEntries.isEmpty)
    }

    /// An untimed event heads its day — above untimed tasks, above
    /// everything timed — and one dated before today is gone.
    @Test func putsUntimedEventsAtTheTopOfTheirDay() {
        let upcoming = UpcomingSchedule(blocks: [
            eventBlock("Timed", "2026-09-28", "09:00", "2026-09-28", "10:00"),
            taskBlock("Untimed task", "2026-09-28"),
            untimedEventBlock("Untimed event", "2026-09-28"),
            untimedEventBlock("Yesterday", "2026-09-27"),
            taskBlock("Thursday task", "2026-10-01", "08:00"),
            untimedEventBlock("Friday", "2026-10-02"),
        ], today: today)

        #expect(titles(of: upcoming.todayEntries) == ["Untimed event", "Untimed task", "Timed"])
        #expect(titles(of: upcoming.thisWeekEntries) == ["Thursday task", "Friday"])
    }

    /// A span carried over from yesterday comes before today's untimed
    /// items.
    @Test func putsCarriedOverSpansBeforeUntimedItems() {
        let entries = UpcomingSchedule(blocks: [
            taskBlock("Untimed task", "2026-09-28"),
            eventBlock("Running", "2026-09-27", "20:00", "2026-09-28", "09:00"),
        ], today: today).todayEntries

        #expect(titles(of: entries) == ["Running", "Untimed task"])
    }

    /// Length runs start to end across days; an untimed event has its
    /// stored duration; a task has none.
    @Test func measuresEachBlocksLength() throws {
        let upcoming = UpcomingSchedule(blocks: [
            eventBlock("Hour", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            eventBlock("Overnight", "2026-09-28", "22:00", "2026-09-29", "02:30"),
            untimedEventBlock("Untimed", "2026-09-28", minutes: 90),
            cloudBlock("Cloud", "2026-09-28", "13:00", "17:00"),
            taskBlock("Task", "2026-09-28", "12:00"),
        ], today: today)

        let lengths = Dictionary(uniqueKeysWithValues: zip(titles(of: upcoming.todayEntries),
                                                           upcoming.todayEntries.map(\.durationMinutes)))
        #expect(lengths["Hour"] == 60)
        #expect(lengths["Overnight"] == 270)
        #expect(lengths["Untimed"] == 90)
        #expect(lengths["Cloud"] == 240)
        #expect(lengths["Task"] == .some(nil))
    }
}
