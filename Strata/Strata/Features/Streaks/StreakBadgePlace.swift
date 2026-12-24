//
//  StreakBadgePlace.swift
//  Strata
//

import Foundation

/// Where a badge sits in its day box, from 0 to 1 each way; 0 and 1 put it right against an edge.
nonisolated struct StreakBadgePlace: Equatable, Sendable {
    let x: Double
    let y: Double

    init(x: Double, y: Double) {
        self.x = min(max(x, 0), 1)
        self.y = min(max(y, 0), 1)
    }

    /// Where badges placed from the card go: the box's top-left corner, a little larger than a ninth of it, kept about 12 pt off its walls.
    static let scatterX = 0.1...0.4
    static let scatterY = 0.1...0.4

    /// A random spot in `scatterX` and `scatterY`, as clear of the day's other badges as a few tries allow.
    static func scattered(
        among others: [StreakBadgePlace], using generator: inout some RandomNumberGenerator
    ) -> StreakBadgePlace {
        let tries = (0..<12).map { _ in
            StreakBadgePlace(x: .random(in: scatterX, using: &generator), y: .random(in: scatterY, using: &generator))
        }
        func room(at spot: StreakBadgePlace) -> Double {
            others.map { hypot($0.x - spot.x, $0.y - spot.y) }.min() ?? .infinity
        }
        return tries.max { room(at: $0) < room(at: $1) } ?? tries[0]
    }
}
