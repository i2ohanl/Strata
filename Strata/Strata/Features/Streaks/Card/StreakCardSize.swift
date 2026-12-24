//
//  StreakCardSize.swift
//  Strata
//

import Foundation

nonisolated enum StreakCardSize: String, Sendable {
    case collapsed
    case grid
    case list

    /// A collapsed card always opens as the grid.
    var afterHeaderClick: StreakCardSize {
        self == .collapsed ? .grid : .collapsed
    }
}
