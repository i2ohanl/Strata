//
//  MonthWeeksGeometryTests.swift
//  StrataTests
//

import CoreGraphics
import Testing
@testable import Strata

struct MonthWeeksGeometryTests {
    private let geometry = MonthWeeksGeometry(
        weeks: MonthGrid(containing: CalendarDate("2026-12-01")!).weeks, size: CGSize(width: 700, height: 500))

    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }

    @Test func findsTheDayUnderAPoint() {
        #expect(geometry.day(at: CGPoint(x: 150, y: 350)) == date("2026-12-21"))
    }

    @Test func aPointOutsideSnapsToTheEdge() {
        #expect(geometry.day(at: CGPoint(x: -20, y: -20)) == date("2026-11-29"))
        #expect(geometry.day(at: CGPoint(x: 900, y: 900)) == date("2027-01-02"))
    }

    @Test func framesADayWhereItsPointsAre() {
        let frame = geometry.frame(of: date("2026-12-21"))
        #expect(frame == CGRect(x: 100, y: 300, width: 100, height: 100))
    }

    @Test func aDayOffTheMonthHasNoFrame() {
        #expect(geometry.frame(of: date("2027-02-10")) == nil)
    }
}
