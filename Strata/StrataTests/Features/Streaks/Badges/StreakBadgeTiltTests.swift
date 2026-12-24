//
//  StreakBadgeTiltTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct StreakBadgeTiltTests {
    private let streak = UUID(uuidString: "6F1B2C3D-0000-4000-8000-000000000001")!
    private let day = CalendarDate("2026-12-21")!

    @Test func theSameBadgeAlwaysLeansTheSameWay() {
        #expect(StreakBadgeTilt.degrees(streak: streak, day: day) == StreakBadgeTilt.degrees(streak: streak, day: day))
    }

    @Test func badgesLeanBothWaysWithinTheLimit() {
        let tilts = (0..<60).map { StreakBadgeTilt.degrees(streak: streak, day: day.adding(days: -$0)) }

        #expect(tilts.allSatisfy { abs($0) <= StreakBadgeTilt.limit })
        #expect(tilts.contains { $0 < -10 })
        #expect(tilts.contains { $0 > 10 })
    }
}
