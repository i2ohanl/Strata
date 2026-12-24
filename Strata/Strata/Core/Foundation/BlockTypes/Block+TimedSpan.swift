//
//  Block+TimedSpan.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    var timedSpan: TimedSpan? {
        switch payload {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            TimedSpan(startDate: startDate, startTime: startTime, endDate: endDate, endTime: endTime)
        case let .cloud(time, _):
            TimedSpan(startDate: time.startDate, startTime: time.startTime, endDate: time.endDate, endTime: time.endTime)
        default:
            nil
        }
    }
}
