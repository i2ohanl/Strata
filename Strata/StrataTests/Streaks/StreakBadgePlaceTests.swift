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

    @Test func scatteredBadgesStayInTheirCorner() {
        var generator = SeededGenerator(seed: 1)
        for _ in 0..<50 {
            let place = StreakBadgePlace.scattered(among: [], using: &generator)
            #expect(StreakBadgePlace.scatterX.contains(place.x) && StreakBadgePlace.scatterY.contains(place.y))
        }
    }

    @Test func scatteredBadgesDontLandInTheSameSpot() {
        var generator = SeededGenerator(seed: 2)
        var places: [StreakBadgePlace] = []
        for _ in 0..<4 { places.append(.scattered(among: places, using: &generator)) }

        for (index, place) in places.enumerated() {
            for other in places[(index + 1)...] {
                #expect(hypot(place.x - other.x, place.y - other.y) > 0.05)
            }
        }
    }

    @Test func scatteringVaries() {
        var generator = SeededGenerator(seed: 3)
        let places = (0..<5).map { _ in StreakBadgePlace.scattered(among: [], using: &generator) }
        #expect(Set(places.map(\.x)).count > 1)
    }
}
