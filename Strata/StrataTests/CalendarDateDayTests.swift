//
//  CalendarDateDayTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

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
