//
//  TimedSpan.swift
//  Strata
//

import Foundation

nonisolated struct TimedSpan: Equatable {
    let startDate: CalendarDate
    let startTime: ClockTime
    let endDate: CalendarDate
    let endTime: ClockTime

    var durationMinutes: Int {
        endDate.minutes(at: endTime, since: startDate) - startTime.minutesSinceMidnight
    }

    func minuteRange(clippedTo day: CalendarDate) -> Range<Int> {
        let start = max(startDate.minutes(at: startTime, since: day), 0)
        let end = min(endDate.minutes(at: endTime, since: day), ClockTime.minutesPerDay)
        return start..<max(start, end)
    }

    func hasEnded(before day: CalendarDate) -> Bool {
        // Ending at 00:00 on `day` means it ended the day before.
        endDate < day || (endDate == day && endTime.minutesSinceMidnight == 0)
    }
}
