//
//  MonthDayEntries.swift
//  Strata
//

import Foundation

nonisolated struct MonthDayEntries: Equatable {
    private let entriesByDay: [CalendarDate: [BlockOnDay]]

    init(blocks: [Block], grid: MonthGrid) {
        var byDay: [CalendarDate: [BlockOnDay]] = [:]
        for block in blocks {
            for entry in Self.entries(for: block, in: grid) {
                byDay[entry.day, default: []].append(entry)
            }
        }
        entriesByDay = byDay.mapValues(BlockOnDay.sortedStably)
    }

    func entries(on day: CalendarDate) -> [BlockOnDay] {
        entriesByDay[day] ?? []
    }

    private static func entries(for block: Block, in grid: MonthGrid) -> [BlockOnDay] {
        guard let first = grid.days.first, let last = grid.days.last else { return [] }
        switch block.payload {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            let span = TimedSpan(startDate: startDate, startTime: startTime, endDate: endDate, endTime: endTime)
            return grid.days.filter { $0 >= startDate && !span.hasEnded(before: $0) }.map {
                BlockOnDay(block: block, day: $0, shownStartTime: $0 == startDate ? startTime : nil)
            }
        case let .event(.unplaced(startDate, _), _):
            return startDate < first || startDate > last
                ? [] : [BlockOnDay(block: block, day: startDate, shownStartTime: nil)]
        case let .task(.placed(date, time, _), _):
            return date < first || date > last ? [] : [BlockOnDay(block: block, day: date, shownStartTime: time)]
        case let .task(.unplaced(date), _):
            return date < first || date > last ? [] : [BlockOnDay(block: block, day: date, shownStartTime: nil)]
        default:
            return []
        }
    }
}
