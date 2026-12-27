//
//  BlockOnDay.swift
//  Strata
//

import Foundation

nonisolated struct BlockOnDay: Identifiable, Equatable {
    let block: Block
    let day: CalendarDate
    let shownStartTime: ClockTime?

    var id: UUID { block.id }

    var isTask: Bool {
        if case .task = block.payload { true } else { false }
    }

    var isDoneTask: Bool {
        if case let .task(_, content) = block.payload { content.done } else { false }
    }

    var isCarriedOverFromEarlierDay: Bool { day != Self.startDate(of: block) }

    var durationMinutes: Int? {
        if case let .event(.unplaced(_, durationMinutes), _) = block.payload { return durationMinutes }
        return block.timedSpan?.durationMinutes
    }

    func minuteRange(clippedTo day: CalendarDate) -> Range<Int>? {
        block.timedSpan?.minuteRange(clippedTo: day)
    }

    private static func startDate(of block: Block) -> CalendarDate? {
        switch block.payload {
        case let .event(time, _): time.startDate
        case let .task(time, _): time.date
        case let .cloud(time, _): time.startDate
        default: nil
        }
    }
}
