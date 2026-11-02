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
        let entry: PerDayTimelineEntry
        /// Where it is drawn on the clock, in minutes into the day: its
        /// own span, lengthened to `minimumMinutes` if shorter.
        let minutes: Range<Int>
        /// Its column among the things it overlaps, from the left.
        let column: Int
        /// How many columns share its width: the most that are side by
        /// side anywhere it overlaps.
        let columnCount: Int

        var id: UUID { entry.id }
    }

    /// The least a placed thing is drawn at.
    static let minimumMinutes = 30
    static let minutesInDay = 24 * 60

    let day: CalendarDate
    /// Untimed events, then untimed tasks.
    let untimed: [PerDayTimelineEntry]
    /// In order of start.
    let placed: [Placed]

    /// `blocks` laid out on `day`; those that don't touch it are left out.
    init(blocks: [Block], on day: CalendarDate) {
        self.day = day

        let entries = blocks.compactMap { Self.entry($0, on: day) }
        // Events first, then tasks, each in the order they came in.
        let untimed = entries.filter { $0.startTime == nil && $0.minuteRange(clippedTo: day) == nil }
        self.untimed = untimed.filter { !$0.isTask } + untimed.filter(\.isTask)

        let spans = entries
            .compactMap { entry in Self.span(of: entry, on: day).map { (entry: entry, minutes: $0) } }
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
    /// span that began earlier — the same reading as the rail's `PerDayTimelineEntry`.
    private static func entry(_ block: Block, on day: CalendarDate) -> PerDayTimelineEntry? {
        if let span = block.timedSpan { return spanEntry(block, span, on: day) }
        switch block.payload {
        case let .event(.unplaced(startDate, _), _):
            return startDate == day ? PerDayTimelineEntry(block: block, day: day, startTime: nil) : nil
        case let .task(.placed(date, time, _), _):
            return date == day ? PerDayTimelineEntry(block: block, day: day, startTime: time) : nil
        case let .task(.unplaced(date), _):
            return date == day ? PerDayTimelineEntry(block: block, day: day, startTime: nil) : nil
        default:
            return nil
        }
    }

    private static func spanEntry(_ block: Block, _ span: TimedSpan, on day: CalendarDate) -> PerDayTimelineEntry? {
        let entry = PerDayTimelineEntry(block: block, day: day,
                                        startTime: span.startDate == day ? span.startTime : nil)
        guard let minutes = entry.minuteRange(clippedTo: day), !minutes.isEmpty else { return nil }
        return entry
    }

    /// Where `entry` is drawn, cut to the day. A task is a point, drawn from
    /// its time; an untimed thing has none.
    private static func span(of entry: PerDayTimelineEntry, on day: CalendarDate) -> Range<Int>? {
        let minutes: Range<Int>
        if let span = entry.minuteRange(clippedTo: day) {
            minutes = span
        } else if let time = entry.startTime {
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
    private static func assignColumns(_ spans: [(entry: PerDayTimelineEntry, minutes: Range<Int>)]) -> [Placed] {
        var placed: [Placed] = []
        var cluster: [(entry: PerDayTimelineEntry, minutes: Range<Int>, column: Int)] = []
        var columnEnds: [Int] = []
        var clusterEnd = 0

        func flush() {
            let count = columnEnds.count
            placed += cluster.map {
                Placed(entry: $0.entry, minutes: $0.minutes, column: $0.column, columnCount: count)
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
