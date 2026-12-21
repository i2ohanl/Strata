//
//  StreakBadgePlaceTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct StreakBadgePlaceTests {
    @Test func aPlaceOutsideTheBoxIsPulledToItsEdge() {
        #expect(StreakBadgePlace(x: -0.2, y: 1.3) == StreakBadgePlace(x: 0, y: 1))
    }

    @Test func fourBadgesInARowGetFourSpots() {
        var places: [StreakBadgePlace] = []
        for _ in 0..<4 { places.append(.clear(of: places)) }

        #expect(places.map { ($0.x * 3).rounded() } == [0, 1, 2, 3])
        #expect(places.allSatisfy { $0.y == 1 })
    }

    @Test func aSpotTakenByADroppedBadgeIsSkipped() {
        #expect(StreakBadgePlace.clear(of: [StreakBadgePlace(x: 0.1, y: 0.9)]) == StreakBadgePlace(x: 1.0 / 3, y: 1))
    }

    @Test func aBadgeHigherUpLeavesTheBottomFree() {
        #expect(StreakBadgePlace.clear(of: [StreakBadgePlace(x: 0, y: 0)]) == StreakBadgePlace(x: 0, y: 1))
    }
}
