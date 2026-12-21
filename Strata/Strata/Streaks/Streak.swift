//
//  Streak.swift
//  Strata
//

import Foundation

nonisolated struct Streak: Identifiable, Equatable, Sendable {
    let id: UUID
    let ownerID: UUID
    var name: String
    var icon: StreakIcon
    var color: StreakColor
    var target: StreakTarget
    /// Its order on the card.
    var position: Int
    var updatedAt: Date
}
