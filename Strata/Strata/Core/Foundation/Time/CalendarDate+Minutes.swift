//
//  CalendarDate+Minutes.swift
//  Strata
//

import Foundation

nonisolated extension CalendarDate {
    private static let minutesEpoch = CalendarDate(year: 2000, month: 1, day: 1)!

    func minutes(at time: ClockTime, since day: CalendarDate) -> Int {
        days(since: day) * ClockTime.minutesPerDay + time.minutesSinceMidnight
    }

    func minutesSinceEpoch(at time: ClockTime) -> Int {
        minutes(at: time, since: Self.minutesEpoch)
    }

    static func dateAndTime(atMinutesSinceEpoch minutes: Int) -> (CalendarDate, ClockTime) {
        let days = Int((Double(minutes) / Double(ClockTime.minutesPerDay)).rounded(.down))
        let minuteOfDay = minutes - days * ClockTime.minutesPerDay
        let time = ClockTime(hour: minuteOfDay / ClockTime.minutesPerHour, minute: minuteOfDay % ClockTime.minutesPerHour)!
        return (minutesEpoch.adding(days: days), time)
    }
}
