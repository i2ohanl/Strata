//
//  RailTimelineGroups.swift
//  Strata
//

import Foundation

nonisolated struct RailTimelineGroups: Equatable {
    let today: CalendarDate
    private(set) var todayEntries: [PerDayTimelineEntry] = []
    private(set) var tomorrowEntries: [PerDayTimelineEntry] = []
    private(set) var thisWeekEntries: [PerDayTimelineEntry] = []
    private(set) var laterEntries: [PerDayTimelineEntry] = []

    var tomorrow: CalendarDate { today.adding(days: 1) }
    var thisWeekLastDay: CalendarDate { tomorrow.adding(days: 7) }

    init(blocks: [Block], today: CalendarDate) {
        self.today = today
        let upcomingEntries = blocks.compactMap { Self.upcomingEntry(for: $0, today: today) }
        for entry in Self.sortedStably(upcomingEntries) {
            switch entry.day {
            case today: todayEntries.append(entry)
            case tomorrow: tomorrowEntries.append(entry)
            case ...thisWeekLastDay: thisWeekEntries.append(entry)
            default: laterEntries.append(entry)
            }
        }
    }

    private static func sortedStably(_ entries: [PerDayTimelineEntry]) -> [PerDayTimelineEntry] {
        entries.enumerated()
            .sorted { a, b in
                a.element.sortKey == b.element.sortKey ? a.offset < b.offset : a.element.sortKey < b.element.sortKey
            }
            .map(\.element)
    }

    private static func upcomingEntry(for block: Block, today: CalendarDate) -> PerDayTimelineEntry? {
        if let span = block.timedSpan { return spanEntry(block, span, today: today) }
        return switch block.payload {
        case let .event(.unplaced(startDate, _), _):
            startDate < today ? nil : PerDayTimelineEntry(block: block, day: startDate, startTime: nil)
        case let .task(.placed(date, time, _), _):
            date < today ? nil : PerDayTimelineEntry(block: block, day: date, startTime: time)
        case let .task(.unplaced(date), _):
            date < today ? nil : PerDayTimelineEntry(block: block, day: date, startTime: nil)
        default:
            nil
        }
    }

    private static func spanEntry(_ block: Block, _ span: TimedSpan, today: CalendarDate) -> PerDayTimelineEntry? {
        if span.hasEnded(before: today) { return nil }
        if span.startDate >= today {
            return PerDayTimelineEntry(block: block, day: span.startDate, startTime: span.startTime)
        }
        return PerDayTimelineEntry(block: block, day: today, startTime: nil)
    }
}

private nonisolated extension PerDayTimelineEntry {
    enum PositionInDay: Comparable {
        case carriedOver, untimedEvent, untimedTask, timed
    }

    var positionInDay: PositionInDay {
        if startTime != nil { return .timed }
        if isCarriedOverFromEarlierDay { return .carriedOver }
        return isTask ? .untimedTask : .untimedEvent
    }

    var sortKey: (CalendarDate, PositionInDay, Int) {
        (day, positionInDay, startTime?.minutesSinceMidnight ?? 0)
    }
}
