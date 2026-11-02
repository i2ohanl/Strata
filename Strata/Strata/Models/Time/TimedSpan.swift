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

    private static let minutesInDay = 24 * 60

    var durationMinutes: Int {
        Self.minutes(from: startDate, to: endDate, endTime) - startTime.minutesSinceMidnight
    }

    func minuteRange(clippedTo day: CalendarDate) -> Range<Int> {
        let start = max(Self.minutes(from: day, to: startDate, startTime), 0)
        let end = min(Self.minutes(from: day, to: endDate, endTime), Self.minutesInDay)
        return start..<max(start, end)
    }

    func hasEnded(before day: CalendarDate) -> Bool {
        // Ending at 00:00 on `day` means it ended the day before.
        endDate < day || (endDate == day && endTime.minutesSinceMidnight == 0)
    }

    private static func minutes(from day: CalendarDate, to date: CalendarDate, _ time: ClockTime) -> Int {
        date.days(since: day) * minutesInDay + time.minutesSinceMidnight
    }
}
