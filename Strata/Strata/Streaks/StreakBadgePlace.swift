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

    /// Along the bottom edge, which events fill last: the spot farthest from any other badge, leftmost first.
    static func clear(of others: [StreakBadgePlace]) -> StreakBadgePlace {
        let spots = (0...3).map { StreakBadgePlace(x: Double($0) / 3, y: 1) }
        func room(at spot: StreakBadgePlace) -> Double {
            others.map { hypot($0.x - spot.x, $0.y - spot.y) }.min() ?? .infinity
        }
        let enough = 0.2
        return spots.first { room(at: $0) >= enough }
            ?? spots.max { room(at: $0) < room(at: $1) }
            ?? spots[0]
    }
}
