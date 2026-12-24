//
//  StreakBadgeTilt.swift
//  Strata
//

import Foundation

/// How far a badge on the calendar leans, like a pin pushed in by hand.
/// Worked out from the streak and the day, so it is the same every time without being stored.
nonisolated enum StreakBadgeTilt {
    static let limit = 30.0

    static func degrees(streak: UUID, day: CalendarDate) -> Double {
        // FNV-1a, since Swift's own hashing changes from one launch to the next.
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in "\(streak.uuidString) \(day)".utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        let fraction = Double(hash % 10_001) / 10_000
        return (fraction * 2 - 1) * limit
    }
}
