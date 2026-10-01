//
//  ClockTimeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ClockTimeTests {

    @Test func parsesAndRendersTheStorageForm() throws {
        let time = try #require(ClockTime("10:00"))

        #expect(time.hour == 10)
        #expect(time.minute == 0)
        #expect(time.description == "10:00")
    }

    @Test(arguments: ["9:00", "10:0", "24:00", "10:60", "1000", "", "ten"])
    func rejectsMalformedOrOutOfRangeStrings(string: String) {
        #expect(ClockTime(string) == nil)
    }

    @Test func acceptsTheBoundaries() {
        #expect(ClockTime(hour: 0, minute: 0) != nil)
        #expect(ClockTime(hour: 23, minute: 59) != nil)
    }

    @Test func sortsInClockOrder() throws {
        let times = [
            try #require(ClockTime("14:00")),
            try #require(ClockTime("09:30")),
            try #require(ClockTime("09:05")),
        ]

        #expect(times.sorted().map(\.description) == ["09:05", "09:30", "14:00"])
    }

    /// The time an instant shows depends on the zone asked about.
    @Test func readsTheTimeOfAnInstantInAZone() {
        let instant = Date(timeIntervalSince1970: 1_790_517_600)  // 2026-09-27 14:00 UTC
        #expect(ClockTime(instant, in: .gmt) == ClockTime("14:00"))
        #expect(ClockTime(instant, in: TimeZone(identifier: "Australia/Melbourne")!) == ClockTime("00:00"))
    }

    @Test func measuresMinutesSinceMidnight() throws {
        #expect(try #require(ClockTime("00:00")).minutesSinceMidnight == 0)
        #expect(try #require(ClockTime("10:30")).minutesSinceMidnight == 630)
        #expect(try #require(ClockTime("23:59")).minutesSinceMidnight == 1439)
    }

    @Test func roundTripsThroughJSON() throws {
        let time = try #require(ClockTime("09:30"))

        let data = try JSONEncoder().encode(time)
        #expect(String(decoding: data, as: UTF8.self) == "\"09:30\"")
        #expect(try JSONDecoder().decode(ClockTime.self, from: data) == time)
    }
}
