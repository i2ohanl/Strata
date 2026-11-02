//
//  EventTimeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct EventTimeTests {

    /// The exact blob shape §5 specifies.
    @Test func decodesThePlacedStorageForm() throws {
        let json = """
            {
                "start_date": "2026-09-14",
                "start_time": "10:00",
                "end_date":   "2026-09-14",
                "end_time":   "11:30",
                "timezone":   "Australia/Melbourne"
            }
            """

        let time = try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))

        guard case let .placed(startDate, startTime, endDate, endTime, timezone) = time else {
            Issue.record("expected a placed event, got \(time)")
            return
        }

        #expect(startDate.description == "2026-09-14")
        #expect(startTime.description == "10:00")
        #expect(endDate.description == "2026-09-14")
        #expect(endTime.description == "11:30")
        #expect(timezone.identifier == "Australia/Melbourne")
    }

    /// §4: unplaced means the time keys are *absent*, not null.
    @Test func decodesTheUnplacedStorageForm() throws {
        let json = #"{ "start_date": "2026-09-14", "duration": 90 }"#

        let time = try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))

        #expect(time == .unplaced(
            startDate: try #require(CalendarDate("2026-09-14")),
            durationMinutes: 90))
        #expect(!time.isPlaced)
    }

    @Test func placedRoundTripsUnchanged() throws {
        let time = EventTime.placed(
            startDate: try #require(CalendarDate("2026-09-14")),
            startTime: try #require(ClockTime("10:00")),
            endDate: try #require(CalendarDate("2026-09-14")),
            endTime: try #require(ClockTime("11:30")),
            timezone: try #require(TimeZoneID("Australia/Melbourne")))

        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(EventTime.self, from: data) == time)
        #expect(try encodedKeys(time) ==
                ["start_date", "start_time", "end_date", "end_time", "timezone"])
    }

    @Test func unplacedWritesNoTimeKeys() throws {
        let time = EventTime.unplaced(
            startDate: try #require(CalendarDate("2026-09-14")),
            durationMinutes: 90)

        #expect(try encodedKeys(time) == ["start_date", "duration"])
        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(EventTime.self, from: data) == time)
    }

    @Test func startDateIsAvailableWhicheverCase() throws {
        let expected = try #require(CalendarDate("2026-09-14"))

        let placed = EventTime.placed(
            startDate: expected,
            startTime: try #require(ClockTime("10:00")),
            endDate: expected,
            endTime: try #require(ClockTime("11:30")),
            timezone: try #require(TimeZoneID("Australia/Melbourne")))

        #expect(placed.startDate == expected)
        #expect(EventTime.unplaced(startDate: expected, durationMinutes: 30).startDate == expected)
    }

    @Test func placedRequiresEveryTimeKey() {
        let json = #"{ "start_date": "2026-09-14", "start_time": "10:00" }"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))
        }
    }
}
