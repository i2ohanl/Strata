//
//  CalendarPreviewLayout.swift
//  Strata
//

import Foundation

/// Unlike the upcoming rail, each placed item sits at its own minute, so gaps on screen match gaps on the clock.
nonisolated struct CalendarPreviewLayout: Equatable {
    struct Placed: Identifiable, Equatable {
        let entry: BlockOnDay
        let drawnMinutes: Range<Int>
        let column: Int
        let columnCount: Int

        var id: UUID { entry.id }
    }

    static let minimumDrawnMinutes = RailScale.minutesPerTaskRow

    let day: CalendarDate
    let untimed: [BlockOnDay]
    let placed: [Placed]

    init(blocks: [Block], on day: CalendarDate) {
        self.day = day

        let entries = blocks.compactMap { Self.blockOnDay($0, on: day) }
        // Events first, then tasks, each in the order they came in.
        let untimed = entries.filter { $0.shownStartTime == nil && $0.minuteRange(clippedTo: day) == nil }
        self.untimed = untimed.filter { !$0.isTask } + untimed.filter(\.isTask)

        let spans = entries
            .compactMap { entry in Self.drawnMinutes(of: entry, on: day).map { (entry: entry, minutes: $0) } }
            .sorted { $0.minutes.lowerBound < $1.minutes.lowerBound }
        placed = Self.assignColumns(spans)
    }

    static func days(from start: CalendarDate, to end: CalendarDate) -> [CalendarDate] {
        let count = max(end.days(since: start), 0) + 1
        return (0..<count).map { start.adding(days: $0) }
    }

    // MARK: - Pieces

    private static func blockOnDay(_ block: Block, on day: CalendarDate) -> BlockOnDay? {
        if let span = block.timedSpan { return blockOnDay(block, span, on: day) }
        switch block.payload {
        case let .event(.unplaced(startDate, _), _):
            return startDate == day ? BlockOnDay(block: block, day: day, shownStartTime: nil) : nil
        case let .task(.placed(date, time, _), _):
            return date == day ? BlockOnDay(block: block, day: day, shownStartTime: time) : nil
        case let .task(.unplaced(date), _):
            return date == day ? BlockOnDay(block: block, day: day, shownStartTime: nil) : nil
        default:
            return nil
        }
    }

    private static func blockOnDay(_ block: Block, _ span: TimedSpan, on day: CalendarDate) -> BlockOnDay? {
        let entry = BlockOnDay(block: block, day: day,
                                        shownStartTime: span.startDate == day ? span.startTime : nil)
        guard let minutes = entry.minuteRange(clippedTo: day), !minutes.isEmpty else { return nil }
        return entry
    }

    private static func drawnMinutes(of entry: BlockOnDay, on day: CalendarDate) -> Range<Int>? {
        let minutes: Range<Int>
        if let span = entry.minuteRange(clippedTo: day) {
            minutes = span
        } else if let time = entry.shownStartTime {
            minutes = time.minutesSinceMidnight..<time.minutesSinceMidnight
        } else {
            return nil
        }
        let end = min(max(minutes.upperBound, minutes.lowerBound + minimumDrawnMinutes), ClockTime.minutesPerDay)
        // A thing that starts in the last half hour runs to midnight, no further.
        return min(minutes.lowerBound, end - 1)..<end
    }

    private static func assignColumns(_ spans: [(entry: BlockOnDay, minutes: Range<Int>)]) -> [Placed] {
        var placed: [Placed] = []
        var cluster: [(entry: BlockOnDay, minutes: Range<Int>, column: Int)] = []
        var columnEnds: [Int] = []
        var clusterEnd = 0

        func flush() {
            let count = columnEnds.count
            placed += cluster.map {
                Placed(entry: $0.entry, drawnMinutes: $0.minutes, column: $0.column, columnCount: count)
            }
            cluster = []
            columnEnds = []
        }

        for span in spans {
            if !cluster.isEmpty, span.minutes.lowerBound >= clusterEnd { flush() }
            let column = columnEnds.firstIndex { $0 <= span.minutes.lowerBound } ?? columnEnds.count
            if column == columnEnds.count { columnEnds.append(0) }
            columnEnds[column] = span.minutes.upperBound
            clusterEnd = max(cluster.isEmpty ? 0 : clusterEnd, span.minutes.upperBound)
            cluster.append((span.entry, span.minutes, column))
        }
        flush()
        return placed
    }
}
