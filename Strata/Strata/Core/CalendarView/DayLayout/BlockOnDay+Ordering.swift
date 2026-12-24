//
//  BlockOnDay+Ordering.swift
//  Strata
//

import Foundation

nonisolated extension BlockOnDay {
    enum PositionInDay: Comparable {
        case carriedOver, untimedEvent, untimedTask, timed
    }

    var positionInDay: PositionInDay {
        if shownStartTime != nil { return .timed }
        if isCarriedOverFromEarlierDay { return .carriedOver }
        return isTask ? .untimedTask : .untimedEvent
    }

    var sortKey: (CalendarDate, PositionInDay, Int) {
        (day, positionInDay, shownStartTime?.minutesSinceMidnight ?? 0)
    }

    static func sortedStably(_ entries: [BlockOnDay]) -> [BlockOnDay] {
        entries.enumerated()
            .sorted { a, b in
                a.element.sortKey == b.element.sortKey ? a.offset < b.offset : a.element.sortKey < b.element.sortKey
            }
            .map(\.element)
    }
}
