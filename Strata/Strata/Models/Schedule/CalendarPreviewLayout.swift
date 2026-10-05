//
//  CalendarPreviewLayout.swift
//  Strata
//

import Foundation

/// One day of a project's events, tasks and clouds laid on a real clock:
/// each placed thing sits at its own minute, so a gap between two of them
/// is as long as the time between them — unlike the upcoming rail, which
/// stacks rows one after another.
///
/// Placed things are given a column among the ones they overlap, so
/// overlaps sit side by side (§4: events, tasks and clouds all stack
/// freely). Untimed events and tasks have no place on the clock; they are
/// kept apart as the day's strip (§4).
///
/// Nothing is shorter than half an hour, so a task — a point — and a short
/// event are both as tall as a task row on the rail.
nonisolated struct CalendarPreviewLayout: Equatable {
    struct Placed: Identifiable, Equatable {
        let item: UpcomingSchedule.Item
        /// Where it is drawn on the clock, in minutes into the day: its
        /// own span, lengthened to `minimumMinutes` if shorter.
        let minutes: Range<Int>
        /// Its column among the things it overlaps, from the left.
        let column: Int
        /// How many columns share its width: the most that are side by
        /// side anywhere it overlaps.
        let columnCount: Int

        var id: UUID { item.id }
    }

    /// The least a placed thing is drawn at.
    static let minimumMinutes = 30
    static let minutesInDay = 24 * 60

    let day: CalendarDate
    /// Untimed events, then untimed tasks.
    let untimed: [UpcomingSchedule.Item]
    /// In order of start.
    let placed: [Placed]

    /// `blocks` laid out on `day`; those that don't touch it are left out.
    init(blocks: [Block], on day: CalendarDate) {
        self.day = day

        let items = blocks.compactMap { Self.item($0, on: day) }
        // Events first, then tasks, each in the order they came in.
        let untimed = items.filter { $0.time == nil && $0.minutes(on: day) == nil }
        self.untimed = untimed.filter { !$0.isTask } + untimed.filter(\.isTask)

        let spans = items
            .compactMap { item in Self.span(of: item, on: day).map { (item: item, minutes: $0) } }
            .sorted { $0.minutes.lowerBound < $1.minutes.lowerBound }
        placed = Self.assignColumns(spans)
    }

    /// The days from `start` to `end`, inclusive — just `start` when the
    /// end isn't after it.
    static func days(from start: CalendarDate, to end: CalendarDate) -> [CalendarDate] {
        let count = max(end.days(since: start), 0) + 1
        return (0..<count).map { start.adding(days: $0) }
    }

    // MARK: - Pieces

    /// `block` as it falls on `day`, or `nil` when it doesn't touch it. Time
    /// is its start when that's `day`, and `nil` for an untimed thing or a
    /// span that began earlier — the same reading as `UpcomingSchedule.Item`.
    private static func item(_ block: Block, on day: CalendarDate) -> UpcomingSchedule.Item? {
        switch block.kind {
        case let .event(.placed(startDate, startTime, _, _, _), _):
            return spanItem(block, startDate, startTime, on: day)
        case let .cloud(time, _):
            return spanItem(block, time.startDate, time.startTime, on: day)
        case let .event(.unplaced(startDate, _), _):
            return startDate == day ? UpcomingSchedule.Item(block: block, day: day, time: nil) : nil
        case let .task(.placed(date, time, _), _):
            return date == day ? UpcomingSchedule.Item(block: block, day: day, time: time) : nil
        case let .task(.unplaced(date), _):
            return date == day ? UpcomingSchedule.Item(block: block, day: day, time: nil) : nil
        case .note, .todo, .text, .header2, .project:
            return nil
        }
    }

    private static func spanItem(_ block: Block, _ startDate: CalendarDate, _ startTime: ClockTime,
                                 on day: CalendarDate) -> UpcomingSchedule.Item? {
        let item = UpcomingSchedule.Item(block: block, day: day, time: startDate == day ? startTime : nil)
        guard let minutes = item.minutes(on: day), !minutes.isEmpty else { return nil }
        return item
    }

    /// Where `item` is drawn, cut to the day. A task is a point, drawn from
    /// its time; an untimed thing has none.
    private static func span(of item: UpcomingSchedule.Item, on day: CalendarDate) -> Range<Int>? {
        let minutes: Range<Int>
        if let span = item.minutes(on: day) {
            minutes = span
        } else if let time = item.time {
            minutes = time.minutesSinceMidnight..<time.minutesSinceMidnight
        } else {
            return nil
        }
        let end = min(max(minutes.upperBound, minutes.lowerBound + minimumMinutes), minutesInDay)
        // A thing that starts in the last half hour runs to midnight, no further.
        return min(minutes.lowerBound, end - 1)..<end
    }

    /// Gives each span the first column free where it starts, and every
    /// span in a cluster of overlaps — directly or through others — the
    /// cluster's widest point as its column count.
    private static func assignColumns(_ spans: [(item: UpcomingSchedule.Item, minutes: Range<Int>)]) -> [Placed] {
        var placed: [Placed] = []
        var cluster: [(item: UpcomingSchedule.Item, minutes: Range<Int>, column: Int)] = []
        var columnEnds: [Int] = []
        var clusterEnd = 0

        func flush() {
            let count = columnEnds.count
            placed += cluster.map { Placed(item: $0.item, minutes: $0.minutes, column: $0.column, columnCount: count) }
            cluster = []
            columnEnds = []
        }

        for span in spans {
            if !cluster.isEmpty, span.minutes.lowerBound >= clusterEnd { flush() }
            let column = columnEnds.firstIndex { $0 <= span.minutes.lowerBound } ?? columnEnds.count
            if column == columnEnds.count { columnEnds.append(0) }
            columnEnds[column] = span.minutes.upperBound
            clusterEnd = max(cluster.isEmpty ? 0 : clusterEnd, span.minutes.upperBound)
            cluster.append((span.item, span.minutes, column))
        }
        flush()
        return placed
    }
}

private nonisolated extension UpcomingSchedule.Item {
    var isTask: Bool {
        if case .task = block.kind { true } else { false }
    }
}
