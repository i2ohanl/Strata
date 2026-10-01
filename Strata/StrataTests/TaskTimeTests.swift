//
//  TaskTimeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct TaskTimeTests {

    @Test func decodesThePlacedStorageForm() throws {
        let json = #"{ "date": "2026-09-14", "time": "10:00", "timezone": "Australia/Melbourne" }"#

        let time = try JSONDecoder().decode(TaskTime.self, from: Data(json.utf8))

        #expect(time == .placed(
            date: try #require(CalendarDate("2026-09-14")),
            time: try #require(ClockTime("10:00")),
            timezone: try #require(TimeZoneID("Australia/Melbourne"))))
        #expect(time.isPlaced)
    }

    @Test func decodesTheUnplacedStorageForm() throws {
        let json = #"{ "date": "2026-09-14" }"#

        let time = try JSONDecoder().decode(TaskTime.self, from: Data(json.utf8))

        #expect(time == .unplaced(date: try #require(CalendarDate("2026-09-14"))))
        #expect(!time.isPlaced)
    }

    @Test func unplacedWritesOnlyTheDate() throws {
        let time = TaskTime.unplaced(date: try #require(CalendarDate("2026-09-14")))

        #expect(try encodedKeys(time) == ["date"])
        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(TaskTime.self, from: data) == time)
    }
}
