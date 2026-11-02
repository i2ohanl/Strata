//
//  CloudTime.swift
//  Strata
//

import Foundation

/// Always placed, so a struct rather than an enum.
nonisolated struct CloudTime: Hashable, Sendable, Codable {
    var startDate: CalendarDate
    var startTime: ClockTime
    var endDate: CalendarDate
    var endTime: ClockTime
    var timezone: TimeZoneID

    private enum CodingKeys: String, CodingKey {
        case startDate = "start_date"
        case startTime = "start_time"
        case endDate = "end_date"
        case endTime = "end_time"
        case timezone
    }

    /// Bands that merely touch don't overlap. Instants are compared as
    /// written, which is right while every block is authored in one zone (v1).
    func overlaps(_ other: CloudTime) -> Bool {
        start < other.end && end > other.start
    }

    private static let epoch = CalendarDate(year: 2000, month: 1, day: 1)!

    private var start: Int { Self.instant(startDate, startTime) }
    private var end: Int { Self.instant(endDate, endTime) }

    private static func instant(_ date: CalendarDate, _ time: ClockTime) -> Int {
        date.days(since: epoch) * 1440 + time.minutesSinceMidnight
    }
}
