//
//  MonthDayEntriesTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct MonthDayEntriesTests {
    private let grid = MonthGrid(containing: CalendarDate("2026-11-11")!)

    private func day(_ string: String) -> CalendarDate { CalendarDate(string)! }

    @Test func multiDayEventAppearsOnEveryDayItCovers() {
        let entries = MonthDayEntries(blocks: [
            eventBlock("Overnight", "2026-11-02", "22:00", "2026-11-04", "05:00"),
        ], grid: grid)

        #expect(titles(of: entries.entries(on: day("2026-11-02"))) == ["Overnight"])
        #expect(titles(of: entries.entries(on: day("2026-11-03"))) == ["Overnight"])
        #expect(titles(of: entries.entries(on: day("2026-11-04"))) == ["Overnight"])
        #expect(entries.entries(on: day("2026-11-05")).isEmpty)
    }

    @Test func eventEndingAtMidnightDoesNotSpillOntoTheNextDay() {
        let entries = MonthDayEntries(blocks: [
            eventBlock("Late", "2026-11-02", "22:00", "2026-11-03", "00:00"),
        ], grid: grid)

        #expect(entries.entries(on: day("2026-11-03")).isEmpty)
    }

    @Test func cloudsAreLeftOut() {
        let entries = MonthDayEntries(blocks: [
            cloudBlock("Cloud", "2026-11-11", "08:00", "18:00"),
        ], grid: grid)

        #expect(entries.entries(on: day("2026-11-11")).isEmpty)
    }

    @Test func ordersUntimedFirstThenByTime() {
        let entries = MonthDayEntries(blocks: [
            taskBlock("Five", "2026-11-04", "17:00"),
            eventBlock("Ten", "2026-11-04", "10:00", "2026-11-04", "11:00"),
            taskBlock("Untimed task", "2026-11-04"),
            untimedEventBlock("Untimed event", "2026-11-04"),
        ], grid: grid)

        #expect(titles(of: entries.entries(on: day("2026-11-04")))
            == ["Untimed event", "Untimed task", "Ten", "Five"])
    }

    @Test func itemsOutsideTheGridAreDropped() {
        let entries = MonthDayEntries(blocks: [
            taskBlock("Old", "2026-09-28"),
            untimedEventBlock("Far", "2027-01-05"),
        ], grid: grid)

        #expect(grid.days.allSatisfy { entries.entries(on: $0).isEmpty })
    }

    @Test func daysFromAdjacentMonthsInTheGridAreFilled() {
        let entries = MonthDayEntries(blocks: [taskBlock("Dec", "2026-12-02")], grid: grid)

        #expect(titles(of: entries.entries(on: day("2026-12-02"))) == ["Dec"])
    }
}
