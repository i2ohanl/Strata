//
//  RailDayRowsTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct RailDayRowsTests {
    private let today = CalendarDate("2026-09-28")!

    private func time(_ string: String) -> ClockTime { ClockTime(string)! }

    private func todayRows(_ blocks: [Block]) -> RailDayRows {
        RailDayRows(entries: RailTimelineGroups(blocks: blocks, today: today).todayEntries, day: today)
    }

    private func rowTitles(_ rows: [RailDayRows.Row]) -> [[String]] {
        rows.map { row in
            switch row {
            case let .single(entry): titles(of: [entry])
            case let .overlapGroup(group): titles(of: group.entries)
            }
        }
    }

    /// The line goes above the first thing starting after now — below
    /// untimed items, and below anything already under way.
    @Test func placesNowAboveTheFirstThingStillToStart() {
        let dayRows = todayRows([
            taskBlock("Untimed", "2026-09-28"),
            eventBlock("Ten", "2026-09-28", "10:00", "2026-09-28", "11:00"),
            taskBlock("Five", "2026-09-28", "17:00"),
        ])

        #expect(dayRows.nowLineIndex(at: time("08:00")) == 1)
        #expect(dayRows.nowLineIndex(at: time("10:00")) == 2)
        #expect(dayRows.nowLineIndex(at: time("10:30")) == 2)
        #expect(dayRows.nowLineIndex(at: time("18:00")) == 3)
    }

    /// Overlapping events and clouds share an overlap group, chained through ones in
    /// between, where the first of them was. Touching isn't overlapping,
    /// and tasks stay on their own.
    @Test func gathersOverlappingSpansIntoOneOverlapGroup() {
        let dayRows = todayRows([
            cloudBlock("Cloud", "2026-09-28", "01:00", "05:00"),
            eventBlock("Ended", "2026-09-28", "01:00", "2026-09-28", "02:00"),
            eventBlock("Running", "2026-09-28", "02:40", "2026-09-28", "03:40"),
            taskBlock("Task", "2026-09-28", "03:00"),
            eventBlock("Chained", "2026-09-28", "04:30", "2026-09-28", "06:00"),
            eventBlock("Touching", "2026-09-28", "06:00", "2026-09-28", "07:00"),
        ])

        #expect(rowTitles(dayRows.rows) == [["Cloud", "Ended", "Running", "Chained"], ["Task"], ["Touching"]])
        #expect(dayRows.rows.map(\.isOverlapGroup) == [true, false, true])
        if case let .overlapGroup(group) = dayRows.rows[0] {
            #expect(group.minuteRange == 60..<360)
        } else {
            Issue.record("expected an overlap group")
        }
        // Anything started sits above the line, the overlap group included.
        #expect(dayRows.nowLineIndex(at: time("02:55")) == 1)
    }

    /// A span carried over from yesterday is cut to today, and gathers
    /// with what it overlaps there.
    @Test func cutsCarriedOverSpansToTheDay() {
        let entries = RailTimelineGroups(blocks: [
            eventBlock("Overnight", "2026-09-27", "22:00", "2026-09-28", "02:00"),
            eventBlock("Early", "2026-09-28", "01:00", "2026-09-28", "01:30"),
        ], today: today).todayEntries
        let dayRows = RailDayRows(entries: entries, day: today)

        #expect(rowTitles(dayRows.rows) == [["Overnight", "Early"]])
        #expect(entries[0].minuteRange(clippedTo: today) == 0..<120)
        #expect(dayRows.rows[0].startTime == nil)
    }
}

private extension RailDayRows.Row {
    var isOverlapGroup: Bool {
        if case .overlapGroup = self { true } else { false }
    }
}
