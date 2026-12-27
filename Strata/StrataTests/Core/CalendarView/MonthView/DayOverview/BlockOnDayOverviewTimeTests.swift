//
//  BlockOnDayOverviewTimeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

@MainActor
struct BlockOnDayOverviewTimeTests {
    private let yesterday = "2026-12-27"
    private let today = "2026-12-28"
    private let tomorrow = "2026-12-29"

    private func time(_ block: Block) -> String? {
        let list = DayOverviewLayout(blocks: [block], on: CalendarDate(today)!).list
        return (list.untimed + list.timed).first?.overviewTime
    }

    private func name(_ date: String) -> String { CalendarDate(date)!.formatted("EEEd") }

    @Test func showsStartAndEnd() {
        #expect(time(eventBlock("Meeting", today, "10:00", today, "11:00")) == "10:00 – 11:00")
        #expect(time(cloudBlock("Writing", today, "09:00", "12:00")) == "09:00 – 12:00")
    }

    @Test func namesTheDayOfAnEndOnAnotherDay() {
        #expect(time(eventBlock("In", yesterday, "22:00", today, "05:00")) == "\(name(yesterday)) 22:00 – 05:00")
        #expect(time(eventBlock("Out", today, "22:00", tomorrow, "05:00")) == "22:00 – \(name(tomorrow)) 05:00")
    }

    @Test func endingAtMidnightNamesNoDay() {
        #expect(time(eventBlock("Late", today, "22:00", tomorrow, "00:00")) == "22:00 – 00:00")
    }

    @Test func showsATasksTime() {
        #expect(time(taskBlock("Call", today, "12:30")) == "12:30")
    }

    @Test func untimedThingsShowALengthOrAnyTime() {
        #expect(time(untimedEventBlock("Reading", today, minutes: 90)) == "1h 30m")
        #expect(time(taskBlock("Tickets", today)) == "Any time")
    }
}
