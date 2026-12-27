//
//  BlockOnDay+OverviewTime.swift
//  Strata
//

import Foundation

extension BlockOnDay {
    /// Names the day of a start or end that falls on another one.
    var overviewTime: String {
        if let span = block.timedSpan {
            let start = named(span.startTime, on: span.startDate)
            // Ending at 00:00 still belongs to the day before.
            let endsAtMidnight = span.endDate == day.adding(days: 1) && span.endTime.minutesSinceMidnight == 0
            let end = endsAtMidnight ? span.endTime.description : named(span.endTime, on: span.endDate)
            return "\(start) – \(end)"
        }
        if let shownStartTime { return shownStartTime.description }
        return durationMinutes.map(UpcomingRow.duration(minutes:)) ?? "Any time"
    }

    private func named(_ time: ClockTime, on date: CalendarDate) -> String {
        date == day ? time.description : "\(date.formatted("EEEd")) \(time)"
    }
}
