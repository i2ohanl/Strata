//
//  StreakStore+DayBadges.swift
//  Strata
//

import Foundation

extension StreakStore {
    struct DayBadge: Identifiable, Equatable {
        let streak: Streak
        let place: StreakBadgePlace

        var id: Streak.ID { streak.id }
    }

    /// In the card's order, so a later streak's badge is drawn over an earlier one's.
    func badges(on day: CalendarDate) -> [DayBadge] {
        streaks.compactMap { streak in
            marks[streak.id]?[day].map { DayBadge(streak: streak, place: $0) }
        }
    }
}
