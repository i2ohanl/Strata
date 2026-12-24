//
//  StreakCardFocus.swift
//  Strata
//

import Foundation

/// Where the keyboard is in the streak card.
nonisolated enum StreakCardFocus: Hashable, Sendable {
    case header
    case streak(UUID)
}

/// The card's stops for Tab and the arrows, top to bottom. An empty card has none.
nonisolated struct StreakCardFocusOrder: Equatable, Sendable {
    let stops: [StreakCardFocus]

    init(streakIDs: [UUID], size: StreakCardSize) {
        if streakIDs.isEmpty {
            stops = []
        } else {
            stops = [.header] + (size == .collapsed ? [] : streakIDs.map(StreakCardFocus.streak))
        }
    }

    func stop(_ direction: SidebarHighlight.Direction, from stop: StreakCardFocus) -> StreakCardFocus? {
        guard let index = stops.firstIndex(of: stop) else { return stops.first }
        let neighbour = direction == .next ? index + 1 : index - 1
        return stops.indices.contains(neighbour) ? stops[neighbour] : nil
    }
}
