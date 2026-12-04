//
//  DayPassage.swift
//  Strata
//

import Foundation

/// How much of a stretch of a day has passed as of `now` on `today`, for hatching elapsed time.
nonisolated struct DayPassage: Equatable, Sendable {
    let today: CalendarDate
    let now: ClockTime

    /// All of `minutes` on an earlier day, none on a later one.
    func passedMinutes(of minutes: Range<Int>, on day: CalendarDate) -> Int {
        if day < today { return minutes.count }
        if day > today { return 0 }
        return min(max(now.minutesSinceMidnight - minutes.lowerBound, 0), minutes.count)
    }

    func passedFraction(of minutes: Range<Int>, on day: CalendarDate) -> Double {
        guard !minutes.isEmpty else { return 0 }
        return Double(passedMinutes(of: minutes, on: day)) / Double(minutes.count)
    }
}
