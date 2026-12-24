//
//  MonthGridTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct MonthGridTests {
    @Test func startsOnTheSundayBeforeTheFirst() {
        let grid = MonthGrid(containing: CalendarDate("2026-11-11")!)

        #expect(grid.month == CalendarDate("2026-11-01"))
        #expect(grid.days.first == CalendarDate("2026-11-01"))
        #expect(grid.days.count == 35)
        #expect(grid.days.last == CalendarDate("2026-12-05"))
    }

    @Test func includesEarlierMonthDaysWhenTheFirstIsMidWeek() {
        let grid = MonthGrid(containing: CalendarDate("2026-09-28")!)

        #expect(grid.days.first == CalendarDate("2026-08-30"))
        #expect(!grid.isInMonth(CalendarDate("2026-08-31")!))
        #expect(grid.isInMonth(CalendarDate("2026-09-30")!))
        #expect(grid.weeks.count == 5)
        #expect(grid.weeks[0].count == 7)
    }

    @Test func leavesOutWeeksWhollyInTheNextMonth() {
        #expect(MonthGrid(containing: CalendarDate("2026-02-10")!).weeks.count == 4)
        #expect(MonthGrid(containing: CalendarDate("2026-12-10")!).days.last == CalendarDate("2027-01-02"))
    }

    @Test func runsToSixWeeksWhenTheMonthNeedsThem() {
        let grid = MonthGrid(containing: CalendarDate("2026-08-10")!)

        #expect(grid.weeks.count == 6)
        #expect(grid.days.last == CalendarDate("2026-09-05"))
    }

    @Test func monthArithmeticCrossesYears() {
        #expect(CalendarDate("2026-12-15")!.addingMonths(1) == CalendarDate("2027-01-01"))
        #expect(CalendarDate("2026-01-15")!.addingMonths(-1) == CalendarDate("2025-12-01"))
    }
}
