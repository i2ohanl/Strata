//
//  ItemTimelineLayoutTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ItemTimelineLayoutTests {
    private let day = CalendarDate("2026-12-28")!
    private let zone = TimeZoneID("Australia/Melbourne")!

    private func minute(_ time: String, on date: CalendarDate? = nil) -> Int {
        (date ?? day).minutesSinceEpoch(at: ClockTime(time)!)
    }

    private func event(_ start: String, _ end: String, endingOn endDate: CalendarDate? = nil) -> Block {
        Block(ownerID: UUID(), payload: .event(
            .placed(startDate: day, startTime: ClockTime(start)!, endDate: endDate ?? day, endTime: ClockTime(end)!,
                    timezone: zone), EventContent(title: "Event")), updatedAt: Date())
    }

    private func task(_ time: String?) -> Block {
        Block(ownerID: UUID(), payload: .task(
            time.map { .placed(date: day, time: ClockTime($0)!, timezone: zone) } ?? .unplaced(date: day),
            TaskContent(title: "Task")), updatedAt: Date())
    }

    @Test func showsOnlyWholeHoursInTheWindow() {
        let layout = ItemTimelineLayout(blocks: [], window: minute("13:10")..<minute("16:00"))
        #expect(layout.hours == [minute("14:00"), minute("15:00")])
    }

    @Test func itemsOutsideTheWindowAreLeftOutAndOthersCutToIt() {
        let layout = ItemTimelineLayout(blocks: [event("08:00", "09:00"), event("12:00", "14:00")],
                                        window: minute("13:00")..<minute("16:00"))
        #expect(layout.spans.map(\.minutes) == [minute("13:00")..<minute("14:00")])
        #expect(layout.spans.first?.showsTitle == true)
    }

    @Test func aTaskDoesNotNarrowTheEventItFallsIn() {
        let layout = ItemTimelineLayout(blocks: [event("13:00", "14:00"), task("13:30")],
                                        window: minute("13:00")..<minute("16:00"))
        #expect(layout.spans.map(\.columnCount) == [1])
        #expect(layout.tasks.map(\.minutes.lowerBound) == [minute("13:30")])
    }

    @Test func theHoursRunPastMidnight() {
        let next = day.adding(days: 1)
        let layout = ItemTimelineLayout(blocks: [event("23:00", "02:00", endingOn: next)],
                                        window: minute("22:00")..<minute("03:00", on: next))
        #expect(layout.hours.count == 5)
        #expect(layout.spans.map(\.minutes) == [
            minute("23:00")..<minute("00:00", on: next), minute("00:00", on: next)..<minute("02:00", on: next)])
        #expect(layout.spans.map(\.showsTitle) == [true, false])
    }

    @Test func untimedItemsAreListedApart() {
        let untimed = task(nil)
        #expect(ItemTimelineLayout.untimed([event("08:00", "09:00"), untimed], on: day).map(\.id) == [untimed.id])
    }
}
