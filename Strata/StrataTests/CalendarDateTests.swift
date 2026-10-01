//
//  CalendarDateTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct CalendarDateTests {

    @Test func parsesAndRendersTheStorageForm() throws {
        let date = try #require(CalendarDate("2026-09-14"))

        #expect(date.year == 2026)
        #expect(date.month == 9)
        #expect(date.day == 14)
        #expect(date.description == "2026-09-14")
    }

    @Test func zeroPadsSingleDigitMonthsAndDays() throws {
        let date = try #require(CalendarDate(year: 2026, month: 1, day: 5))
        #expect(date.description == "2026-01-05")
    }

    /// Zero-padding is the reason the string form sorts correctly, so an
    /// unpadded input is rejected rather than normalised.
    @Test(arguments: ["2026-9-14", "2026-09-4", "26-09-14", "2026/09/14", "", "hello"])
    func rejectsMalformedStrings(string: String) {
        #expect(CalendarDate(string) == nil)
    }

    @Test(arguments: [(2026, 13, 1), (2026, 0, 1), (2026, 1, 32), (2026, 4, 31), (2026, 2, 29)])
    func rejectsDatesThatDoNotExist(components: (Int, Int, Int)) {
        #expect(CalendarDate(year: components.0, month: components.1, day: components.2) == nil)
    }

    @Test func acceptsLeapDayInALeapYear() {
        #expect(CalendarDate(year: 2024, month: 2, day: 29) != nil)
        #expect(CalendarDate(year: 2000, month: 2, day: 29) != nil)  // divisible by 400
        #expect(CalendarDate(year: 1900, month: 2, day: 29) == nil)  // divisible by 100
    }

    @Test func sortsInCalendarOrder() throws {
        let dates = [
            try #require(CalendarDate("2026-10-01")),
            try #require(CalendarDate("2025-12-31")),
            try #require(CalendarDate("2026-09-14")),
        ]

        #expect(dates.sorted().map(\.description) == ["2025-12-31", "2026-09-14", "2026-10-01"])
    }

    @Test func roundTripsThroughJSON() throws {
        let date = try #require(CalendarDate("2026-09-14"))

        let data = try JSONEncoder().encode(date)
        #expect(String(decoding: data, as: UTF8.self) == "\"2026-09-14\"")
        #expect(try JSONDecoder().decode(CalendarDate.self, from: data) == date)
    }

    @Test func decodingRejectsAnInvalidDate() {
        let data = Data(#""2026-02-30""#.utf8)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(CalendarDate.self, from: data)
        }
    }
}
