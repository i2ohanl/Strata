//
//  MonthWeekLayoutTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct MonthWeekLayoutTests {
    private let grid = MonthGrid(containing: CalendarDate("2026-11-11")!)

    private func layout(_ blocks: [Block]) -> MonthWeekLayout {
        let entries = MonthDayEntries(blocks: blocks, grid: grid)
        return MonthWeekLayout(entriesByDay: grid.weeks[0].map { entries.entries(on: $0) })
    }

    @Test func spanningBlockKeepsOneRowAndIsMarkedAsContinuing() {
        let week = layout([
            taskBlock("Single", "2026-11-02"),
            eventBlock("Span", "2026-11-02", "22:00", "2026-11-03", "05:00"),
        ])

        #expect(week.rowsByDay[1][0]?.entry.block.calendarTitle == "Span")
        #expect(week.rowsByDay[2][0]?.entry.block.calendarTitle == "Span")
        #expect(week.rowsByDay[1][0]?.continuesToNext == true)
        #expect(week.rowsByDay[1][0]?.continuesFromPrevious == false)
        #expect(week.rowsByDay[2][0]?.continuesFromPrevious == true)
        #expect(week.rowsByDay[2][0]?.continuesToNext == false)
        #expect(week.rowsByDay[1][1]?.entry.block.calendarTitle == "Single")
    }

    @Test func singlesFillRowsAbovePlacedBarsWithoutMovingThem() {
        let week = layout([
            taskBlock("Early", "2026-11-01"),
            eventBlock("Span", "2026-11-01", "09:00", "2026-11-02", "10:00"),
            taskBlock("Later", "2026-11-02"),
        ])

        #expect(week.rowsByDay[0][0]?.entry.block.calendarTitle == "Span")
        #expect(week.rowsByDay[1][0]?.entry.block.calendarTitle == "Span")
        #expect(week.rowsByDay[0][1]?.entry.block.calendarTitle == "Early")
        #expect(week.rowsByDay[1][1]?.entry.block.calendarTitle == "Later")
    }

    @Test func barsThatShareADayGetSeparateRows() {
        let week = layout([
            eventBlock("A", "2026-11-01", "09:00", "2026-11-02", "10:00"),
            eventBlock("B", "2026-11-02", "09:00", "2026-11-03", "10:00"),
        ])

        #expect(week.rowsByDay[1][0]?.entry.block.calendarTitle == "A")
        #expect(week.rowsByDay[1][1]?.entry.block.calendarTitle == "B")
        #expect(week.rowsByDay[2][0] == nil)
        #expect(week.rowsByDay[2][1]?.entry.block.calendarTitle == "B")
    }

    @Test func barDoesNotContinueAcrossTheWeekEdges() {
        let week = layout([eventBlock("Long", "2026-11-07", "09:00", "2026-11-09", "10:00")])

        #expect(week.rowsByDay[6][0]?.continuesToNext == false)
    }
}
