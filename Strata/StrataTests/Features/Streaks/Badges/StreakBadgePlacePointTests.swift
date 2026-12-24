//
//  StreakBadgePlacePointTests.swift
//  StrataTests
//

import CoreGraphics
import Testing
@testable import Strata

struct StreakBadgePlacePointTests {
    private let box = CGSize(width: 160, height: 120)

    @Test func cornersKeepTheWholeBadgeInside() {
        #expect(StreakBadgePlace(x: 0, y: 0).center(in: box, badgeSize: 20) == CGPoint(x: 10, y: 10))
        #expect(StreakBadgePlace(x: 1, y: 1).center(in: box, badgeSize: 20) == CGPoint(x: 150, y: 110))
    }

    @Test func theMiddleIsTheMiddle() {
        #expect(StreakBadgePlace(x: 0.5, y: 0.5).center(in: box, badgeSize: 20) == CGPoint(x: 80, y: 60))
    }

    @Test func aBoxSmallerThanTheBadgeKeepsItAtTheTopLeft() {
        let tiny = CGSize(width: 10, height: 10)
        #expect(StreakBadgePlace(x: 1, y: 1).center(in: tiny, badgeSize: 20) == CGPoint(x: 10, y: 10))
    }
}

struct StreakBadgePlaceFromPointTests {
    private let box = CGSize(width: 160, height: 120)

    @Test func aCentreReadsBackAsThePlaceThatDrawsIt() {
        let place = StreakBadgePlace(x: 0.25, y: 0.75)
        let center = place.center(in: box, badgeSize: 20)
        #expect(StreakBadgePlace(center: center, in: box, badgeSize: 20) == place)
    }

    @Test func aDropAtTheEdgeKeepsTheBadgeInside() {
        #expect(StreakBadgePlace(center: CGPoint(x: 2, y: 119), in: box, badgeSize: 20) == StreakBadgePlace(x: 0, y: 1))
    }
}
