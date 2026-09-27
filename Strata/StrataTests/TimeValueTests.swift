//
//  TimeValueTests.swift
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

/// Day arithmetic, which the upcoming rail's groups are built on.
struct CalendarDateDayTests {

    @Test func addsDaysAcrossMonthAndYearEnds() {
        #expect(CalendarDate("2026-09-28")!.adding(days: 8) == CalendarDate("2026-10-06"))
        #expect(CalendarDate("2026-12-31")!.adding(days: 1) == CalendarDate("2027-01-01"))
        #expect(CalendarDate("2024-03-01")!.adding(days: -1) == CalendarDate("2024-02-29"))
    }

    @Test func countsDaysBetweenDates() {
        let start = CalendarDate("2026-09-28")!
        #expect(CalendarDate("2026-10-06")!.days(since: start) == 8)
        #expect(start.days(since: CalendarDate("2026-10-06")!) == -8)
        #expect(start.days(since: start) == 0)
    }

    /// The day an instant falls on depends on the zone asked about.
    @Test func readsTheDayOfAnInstantInAZone() {
        let instant = Date(timeIntervalSince1970: 1_790_517_600)  // 2026-09-27 14:00 UTC
        #expect(CalendarDate(instant, in: .gmt) == CalendarDate("2026-09-27"))
        #expect(CalendarDate(instant, in: TimeZone(identifier: "Australia/Melbourne")!) == CalendarDate("2026-09-28"))
    }
}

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

struct TimeZoneIDTests {

    @Test func acceptsAKnownIANAName() throws {
        let zone = try #require(TimeZoneID("Australia/Melbourne"))

        #expect(zone.identifier == "Australia/Melbourne")
        #expect(zone.timeZone != nil)
    }

    @Test func creationRejectsAnUnknownName() {
        #expect(TimeZoneID("Mars/Olympus_Mons") == nil)
        #expect(TimeZoneID("") == nil)
    }

    /// Asymmetric on purpose: zones get retired from the IANA database, and a
    /// strict decode would make old rows unreadable.
    @Test func decodingAcceptsAnUnknownNameButCannotResolveIt() throws {
        let data = Data(#""Mars/Olympus_Mons""#.utf8)

        let zone = try JSONDecoder().decode(TimeZoneID.self, from: data)
        #expect(zone.identifier == "Mars/Olympus_Mons")
        #expect(zone.timeZone == nil)
    }

    @Test func decodingRejectsAnEmptyIdentifier() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(TimeZoneID.self, from: Data(#""""#.utf8))
        }
    }

    @Test func currentResolves() {
        #expect(TimeZoneID.current.timeZone != nil)
    }
}
