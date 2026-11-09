//
//  CloudTime.swift
//  Strata
//

import Foundation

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

    /// Touching bands don't overlap. Instants compare as written, which holds while every block is authored in one zone (v1).
    func overlaps(_ other: CloudTime) -> Bool {
        startMinutesSinceEpoch < other.endMinutesSinceEpoch && endMinutesSinceEpoch > other.startMinutesSinceEpoch
    }

    private var startMinutesSinceEpoch: Int { startDate.minutesSinceEpoch(at: startTime) }
    private var endMinutesSinceEpoch: Int { endDate.minutesSinceEpoch(at: endTime) }
}
