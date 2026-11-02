//
//  CalendarPreviewLayoutTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct CalendarPreviewLayoutTests {
    private let owner = UUID()
    private let day = CalendarDate("2026-10-06")!
    private let zone = TimeZoneID("Australia/Melbourne")!

    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }
    private func time(_ string: String) -> ClockTime { ClockTime(string)! }

    private func event(_ title: String, _ start: String, _ startTime: String,
                       _ end: String, _ endTime: String) -> Block {
        Block(ownerID: owner, payload: .event(
            .placed(startDate: date(start), startTime: time(startTime),
                    endDate: date(end), endTime: time(endTime), timezone: zone),
            EventContent(title: title)), updatedAt: Date())
    }

    private func untimedEvent(_ title: String, _ start: String) -> Block {
        Block(ownerID: owner, payload: .event(.unplaced(startDate: date(start), durationMinutes: 60),
                                           EventContent(title: title)), updatedAt: Date())
    }

    private func task(_ title: String, _ on: String, _ at: String? = nil) -> Block {
        let taskTime: TaskTime = if let at {
            .placed(date: date(on), time: time(at), timezone: zone)
        } else {
            .unplaced(date: date(on))
        }
        return Block(ownerID: owner, payload: .task(taskTime, TaskContent(title: title)), updatedAt: Date())
    }

    private func title(_ entry: PerDayTimelineEntry) -> String {
        switch entry.block.payload {
        case let .event(_, content): content.title
        case let .task(_, content): content.title
        case let .cloud(_, content): content.title
        default: "?"
        }
    }

    private func placed(_ blocks: [Block]) -> [String: CalendarPreviewLayout.Placed] {
        let layout = CalendarPreviewLayout(blocks: blocks, on: day)
        return Dictionary(uniqueKeysWithValues: layout.placed.map { (title($0.entry), $0) })
    }

    /// Two hours between a 2pm end and a 4pm start is two hours of clock.
    @Test func keepsTheGapBetweenThings() {
        let byTitle = placed([
            event("A", "2026-10-06", "13:00", "2026-10-06", "14:00"),
            event("B", "2026-10-06", "16:00", "2026-10-06", "17:00"),
        ])
        #expect(byTitle["A"]!.minutes == 780..<840)
        #expect(byTitle["B"]!.minutes == 960..<1020)
        #expect(byTitle["B"]!.minutes.lowerBound - byTitle["A"]!.minutes.upperBound == 120)
        #expect(byTitle["A"]!.columnCount == 1 && byTitle["B"]!.columnCount == 1)
    }

    @Test func putsOverlappingThingsSideBySide() {
        let byTitle = placed([
            event("A", "2026-10-06", "09:00", "2026-10-06", "11:00"),
            event("B", "2026-10-06", "10:00", "2026-10-06", "12:00"),
            event("C", "2026-10-06", "11:00", "2026-10-06", "12:00"),
        ])
        #expect(byTitle["A"]!.column == 0)
        #expect(byTitle["B"]!.column == 1)
        // C starts as A ends, so it takes A's column.
        #expect(byTitle["C"]!.column == 0)
        #expect(byTitle.values.allSatisfy { $0.columnCount == 2 })
    }

    @Test func touchingThingsDoNotShareColumns() {
        let byTitle = placed([
            event("A", "2026-10-06", "09:00", "2026-10-06", "10:00"),
            event("B", "2026-10-06", "10:00", "2026-10-06", "11:00"),
        ])
        #expect(byTitle.values.allSatisfy { $0.column == 0 && $0.columnCount == 1 })
    }

    @Test func drawsATaskAsAHalfHourFromItsTime() {
        let byTitle = placed([task("Call", "2026-10-06", "09:15")])
        #expect(byTitle["Call"]!.minutes == 555..<585)
    }

    @Test func drawsAShortEventAtHalfAnHour() {
        let byTitle = placed([event("Quick", "2026-10-06", "09:00", "2026-10-06", "09:10")])
        #expect(byTitle["Quick"]!.minutes == 540..<570)
    }

    @Test func keepsALateStartInsideTheDay() {
        let byTitle = placed([task("Late", "2026-10-06", "23:50")])
        #expect(byTitle["Late"]!.minutes.upperBound == 1440)
        #expect(byTitle["Late"]!.minutes.lowerBound < 1440)
    }

    @Test func keepsUntimedThingsInTheStrip() {
        let layout = CalendarPreviewLayout(blocks: [
            task("Plain task", "2026-10-06"),
            untimedEvent("Untimed", "2026-10-06"),
            event("Timed", "2026-10-06", "09:00", "2026-10-06", "10:00"),
        ], on: day)
        #expect(layout.untimed.map(title) == ["Untimed", "Plain task"])
        #expect(layout.placed.map { title($0.entry) } == ["Timed"])
    }

    @Test func leavesOutOtherDays() {
        let layout = CalendarPreviewLayout(blocks: [
            task("Yesterday", "2026-10-05", "09:00"),
            untimedEvent("Tomorrow", "2026-10-07"),
            event("Ended at midnight", "2026-10-05", "22:00", "2026-10-06", "00:00"),
        ], on: day)
        #expect(layout.placed.isEmpty && layout.untimed.isEmpty)
    }

    @Test func cutsAMultiDaySpanToEachDay() {
        let span = event("Trip", "2026-10-05", "20:00", "2026-10-07", "08:00")

        let first = CalendarPreviewLayout(blocks: [span], on: date("2026-10-05"))
        #expect(first.placed[0].minutes == 1200..<1440)
        #expect(first.placed[0].entry.startTime == time("20:00"))

        let middle = CalendarPreviewLayout(blocks: [span], on: day)
        #expect(middle.placed[0].minutes == 0..<1440)
        #expect(middle.placed[0].entry.isCarriedOverFromEarlierDay)

        let last = CalendarPreviewLayout(blocks: [span], on: date("2026-10-07"))
        #expect(last.placed[0].minutes == 0..<480)
    }

    @Test func listsEachDayFromStartToEnd() {
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-07"))
                == [date("2026-10-05"), date("2026-10-06"), date("2026-10-07")])
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-05")) == [date("2026-10-05")])
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-01")) == [date("2026-10-05")])
    }
}
