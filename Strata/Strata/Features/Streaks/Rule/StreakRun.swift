//
//  StreakRun.swift
//  Strata
//

import Foundation

/// An unbroken run of a streak, followed one day at a time from its first marked day.
nonisolated struct StreakRun {
    private(set) var count = 0
    private var latestWeek: [(day: CalendarDate, isMarked: Bool)] = []

    init(firstMarkedDay: CalendarDate) {
        mark(firstMarkedDay)
    }

    mutating func mark(_ day: CalendarDate) {
        count += 1
        append(day, isMarked: true)
    }

    /// `false` when this rest day is one too many for any 7-day stretch it falls in, which breaks the run.
    mutating func rest(on day: CalendarDate, target: StreakTarget) -> Bool {
        append(day, isMarked: false)
        var restDays = 0
        for entry in latestWeek.reversed() {
            if !entry.isMarked { restDays += 1 }
            if restDays > target.restDaysAllowed(from: entry.day) { return false }
        }
        return true
    }

    private mutating func append(_ day: CalendarDate, isMarked: Bool) {
        latestWeek.append((day, isMarked))
        latestWeek = latestWeek.suffix(StreakTarget.daysPerWeek)
    }
}
