//
//  BlockTime.swift
//  Strata
//

import Foundation

// The `time` blob, per calendar type (§4). Content blocks have no time at all
// and store SQL NULL, so they appear nowhere in this file.
//
// Placed and unplaced are separate cases rather than optional fields, so a
// start time without a start date cannot be built. §4 leans on the distinction
// directly: the grid draws placed things, the untimed strip holds unplaced ones.
//
// On the wire, unplaced means the time keys are simply absent — so decoding
// chooses its case by asking which keys are present, and encoding writes only
// the keys that case owns. There is no discriminator field.

/// An event's time: a span, either pinned to the clock or floating on a day.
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

    /// The day the event begins, whether or not it is placed. The one field
    /// both cases share, and what the untimed strip groups by.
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

/// A task's time: a point, not a span. §4 — "a 1-minute phone call shouldn't
/// have to be a 30-minute event".
nonisolated enum TaskTime: Hashable, Sendable, Codable {
    case placed(date: CalendarDate, time: ClockTime, timezone: TimeZoneID)
    case unplaced(date: CalendarDate)

    private enum CodingKeys: String, CodingKey {
        case date
        case time
        case timezone
    }

    var isPlaced: Bool {
        if case .placed = self { true } else { false }
    }

    var date: CalendarDate {
        switch self {
        case let .placed(date, _, _): date
        case let .unplaced(date): date
        }
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let date = try container.decode(CalendarDate.self, forKey: .date)

        if container.contains(.time) {
            self = .placed(
                date: date,
                time: try container.decode(ClockTime.self, forKey: .time),
                timezone: try container.decode(TimeZoneID.self, forKey: .timezone))
        } else {
            self = .unplaced(date: date)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case let .placed(date, time, timezone):
            try container.encode(date, forKey: .date)
            try container.encode(time, forKey: .time)
            try container.encode(timezone, forKey: .timezone)

        case let .unplaced(date):
            try container.encode(date, forKey: .date)
        }
    }
}

/// A cloud's time. §4: clouds are **always placed** — an elastic life-area
/// still occupies a definite band of the day. Hence a struct, not an enum.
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

    /// Whether the two bands share any time. Bands that merely touch — one
    /// ending at the minute the next begins — don't overlap. Instants are
    /// compared as written, which is right while every block is authored in
    /// the one home zone (v1).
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
