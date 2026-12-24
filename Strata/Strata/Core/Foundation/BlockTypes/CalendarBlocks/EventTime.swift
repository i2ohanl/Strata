//
//  EventTime.swift
//  Strata
//

import Foundation

/// Unplaced means the time keys are absent on the wire, so decoding picks its case by which keys exist.
nonisolated enum EventTime: Hashable, Sendable, Codable {
    case placed(
        startDate: CalendarDate,
        startTime: ClockTime,
        endDate: CalendarDate,
        endTime: ClockTime,
        timezone: TimeZoneID)

    case unplaced(startDate: CalendarDate, durationMinutes: Int)

    private enum CodingKeys: String, CodingKey {
        case startDate = "start_date"
        case startTime = "start_time"
        case endDate = "end_date"
        case endTime = "end_time"
        case timezone
        case duration
    }

    var isPlaced: Bool {
        if case .placed = self { true } else { false }
    }

    var startDate: CalendarDate {
        switch self {
        case let .placed(startDate, _, _, _, _): startDate
        case let .unplaced(startDate, _): startDate
        }
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let startDate = try container.decode(CalendarDate.self, forKey: .startDate)

        if container.contains(.startTime) {
            self = .placed(
                startDate: startDate,
                startTime: try container.decode(ClockTime.self, forKey: .startTime),
                endDate: try container.decode(CalendarDate.self, forKey: .endDate),
                endTime: try container.decode(ClockTime.self, forKey: .endTime),
                timezone: try container.decode(TimeZoneID.self, forKey: .timezone))
        } else {
            self = .unplaced(
                startDate: startDate,
                durationMinutes: try container.decode(Int.self, forKey: .duration))
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case let .placed(startDate, startTime, endDate, endTime, timezone):
            try container.encode(startDate, forKey: .startDate)
            try container.encode(startTime, forKey: .startTime)
            try container.encode(endDate, forKey: .endDate)
            try container.encode(endTime, forKey: .endTime)
            try container.encode(timezone, forKey: .timezone)

        case let .unplaced(startDate, durationMinutes):
            try container.encode(startDate, forKey: .startDate)
            try container.encode(durationMinutes, forKey: .duration)
        }
    }
}
