//
//  TaskTime.swift
//  Strata
//

import Foundation

/// A point in time, not a span.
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
