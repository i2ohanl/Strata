//
//  StreakStore+BadgeDrop.swift
//  Strata
//

import Foundation

extension StreakStore {
    /// From the card it marks the day; from a day it moves the mark. Badges hidden on the calendar come back.
    func place(_ drop: StreakBadgeDragging.Drop, today: CalendarDate) throws {
        if let source = drop.fromDay {
            try moveMark(drop.streakID, from: source, to: drop.day, at: drop.place, today: today)
        } else {
            try mark(drop.streakID, on: drop.day, at: drop.place, today: today)
        }
        if !showsBadgesOnCalendar { try setShowsBadgesOnCalendar(true) }
    }
}
