//
//  StreakProgress+DueText.swift
//  Strata
//

import Foundation

nonisolated extension StreakProgress {
    func isDue(on today: CalendarDate) -> Bool { nextDue == today }

    func dueText(today: CalendarDate) -> String {
        guard let nextDue else { return "Start today" }
        return nextDue == today ? "Due today" : "By \(nextDue.formatted("EEE"))"
    }
}
