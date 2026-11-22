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

    private func title(_ entry: BlockOnDay) -> String {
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

    @Test func keepsTheGapBetweenThings() {
        let byTitle = placed([
            event("A", "2026-10-06", "13:00", "2026-10-06", "14:00"),
            event("B", "2026-10-06", "16:00", "2026-10-06", "17:00"),
        ])
        #expect(byTitle["A"]!.drawnMinutes == 780..<840)
        #expect(byTitle["B"]!.drawnMinutes == 960..<1020)
        #expect(byTitle["B"]!.drawnMinutes.lowerBound - byTitle["A"]!.drawnMinutes.upperBound == 120)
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
        #expect(byTitle["Call"]!.drawnMinutes == 555..<585)
    }

    @Test func drawsAShortEventAtHalfAnHour() {
        let byTitle = placed([event("Quick", "2026-10-06", "09:00", "2026-10-06", "09:10")])
        #expect(byTitle["Quick"]!.drawnMinutes == 540..<570)
    }

    @Test func keepsALateStartInsideTheDay() {
        let byTitle = placed([task("Late", "2026-10-06", "23:50")])
        #expect(byTitle["Late"]!.drawnMinutes.upperBound == 1440)
        #expect(byTitle["Late"]!.drawnMinutes.lowerBound < 1440)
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
        #expect(first.placed[0].drawnMinutes == 1200..<1440)
        #expect(first.placed[0].entry.shownStartTime == time("20:00"))

        let middle = CalendarPreviewLayout(blocks: [span], on: day)
        #expect(middle.placed[0].drawnMinutes == 0..<1440)
        #expect(middle.placed[0].entry.isCarriedOverFromEarlierDay)

        let last = CalendarPreviewLayout(blocks: [span], on: date("2026-10-07"))
        #expect(last.placed[0].drawnMinutes == 0..<480)
    }

    @Test func listsEachDayFromStartToEnd() {
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-07"))
                == [date("2026-10-05"), date("2026-10-06"), date("2026-10-07")])
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-05")) == [date("2026-10-05")])
        #expect(CalendarPreviewLayout.days(from: date("2026-10-05"), to: date("2026-10-01")) == [date("2026-10-05")])
    }

    // MARK: - Window

    private let window = 480..<1320

    private func layout(within window: Range<Int>, _ blocks: [Block]) -> CalendarPreviewLayout {
        CalendarPreviewLayout(blocks: blocks, on: day, within: window)
    }

    @Test func cutsWhatRunsPastTheWindowAtItsEdges() {
        let placed = layout(within: window, [
            event("Early", "2026-10-06", "07:00", "2026-10-06", "09:00"),
            event("Late", "2026-10-06", "21:00", "2026-10-06", "23:00"),
            event("Inside", "2026-10-06", "08:00", "2026-10-06", "22:00"),
        ]).placed
        let byTitle = Dictionary(uniqueKeysWithValues: placed.map { (title($0.entry), $0) })
        #expect(byTitle["Early"]!.drawnMinutes == 480..<540)
        #expect(byTitle["Early"]!.isCutAtStart && !byTitle["Early"]!.isCutAtEnd)
        #expect(byTitle["Late"]!.drawnMinutes == 1260..<1320)
        #expect(!byTitle["Late"]!.isCutAtStart && byTitle["Late"]!.isCutAtEnd)
        #expect(!byTitle["Inside"]!.isCutAtStart && !byTitle["Inside"]!.isCutAtEnd)
    }

    @Test func cutsADayCarriedOverFromTheDayBefore() {
        let placed = layout(within: window, [event("Overnight", "2026-10-05", "20:00", "2026-10-06", "10:00")]).placed
        #expect(placed.count == 1)
        #expect(placed[0].drawnMinutes == 480..<600)
        #expect(placed[0].isCutAtStart)
    }

    @Test func setsAsideWhatIsWhollyOutsideTheWindow() {
        let result = layout(within: window, [
            event("Dawn", "2026-10-06", "05:00", "2026-10-06", "06:00"),
            event("Up to eight", "2026-10-06", "07:00", "2026-10-06", "08:00"),
            task("Night", "2026-10-06", "23:00"),
            untimedEvent("Untimed", "2026-10-06"),
        ])
        #expect(result.placed.isEmpty)
        #expect(Set(result.outsideWindow.map(title)) == ["Dawn", "Up to eight", "Night"])
        #expect(result.untimed.map(title) == ["Untimed"])
    }

    @Test func doesNotShareRowsWithWhatIsOutsideTheWindow() {
        let placed = layout(within: window, [
            event("Dawn", "2026-10-06", "06:00", "2026-10-06", "07:00"),
            event("Morning", "2026-10-06", "06:30", "2026-10-06", "09:00"),
        ]).placed
        #expect(placed.map { title($0.entry) } == ["Morning"])
        #expect(placed[0].columnCount == 1)
    }

    @Test func neverCutsWithTheWholeDayAsTheWindow() {
        let placed = layout(within: 0..<ClockTime.minutesPerDay, [
            event("Overnight", "2026-10-05", "20:00", "2026-10-06", "10:00"),
            task("Late", "2026-10-06", "23:50"),
        ]).placed
        #expect(placed.allSatisfy { !$0.isCutAtStart && !$0.isCutAtEnd })
    }
}
