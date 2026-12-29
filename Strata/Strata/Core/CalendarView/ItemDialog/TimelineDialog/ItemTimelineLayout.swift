//
//  ItemTimelineLayout.swift
//  Strata
//

import Foundation

/// The hours around a new item and what is already in them, counted in minutes since the epoch so they run past midnight.
nonisolated struct ItemTimelineLayout: Equatable {
    struct Piece: Identifiable, Equatable {
        let entry: BlockOnDay
        let minutes: Range<Int>
        let column: Int
        let columnCount: Int
        /// Off for the part after midnight when the part before it is in the window too.
        let showsTitle: Bool

        var id: String { "\(entry.id)-\(entry.day)" }
    }

    let hours: [Int]
    /// Events and clouds.
    let spans: [Piece]
    let tasks: [Piece]

    init(blocks: [Block], window: Range<Int>) {
        let hour = ClockTime.minutesPerHour
        let firstHour = (window.lowerBound + hour - 1) / hour * hour
        hours = Array(stride(from: firstHour, to: window.upperBound, by: hour))

        let first = CalendarDate.dateAndTime(atMinutesSinceEpoch: window.lowerBound).0
        let last = CalendarDate.dateAndTime(atMinutesSinceEpoch: window.upperBound - 1).0
        let days = CalendarPreviewLayout.days(from: first, to: last)
        let isTask = { (block: Block) in if case .task = block.payload { true } else { false } }
        spans = days.flatMap { Self.pieces(of: blocks.filter { !isTask($0) }, on: $0, in: window) }
        // Laid out apart from the rest, so a task's line runs across the event it falls in.
        tasks = days.flatMap { Self.pieces(of: blocks.filter(isTask), on: $0, in: window) }
    }

    /// Untimed events, then untimed tasks.
    static func untimed(_ blocks: [Block], on day: CalendarDate) -> [Block] {
        CalendarPreviewLayout(blocks: blocks, on: day).untimed.map(\.block)
    }

    private static func pieces(of blocks: [Block], on day: CalendarDate, in window: Range<Int>) -> [Piece] {
        let midnight = day.minutesSinceEpoch(at: ClockTime(hour: 0, minute: 0)!)
        let shown = (window.lowerBound - midnight)..<(window.upperBound - midnight)
        return CalendarPreviewLayout(blocks: blocks, on: day,
                                     within: shown.clamped(to: 0..<ClockTime.minutesPerDay)).placed.map {
            Piece(entry: $0.entry,
                  minutes: (midnight + $0.drawnMinutes.lowerBound)..<(midnight + $0.drawnMinutes.upperBound),
                  column: $0.column, columnCount: $0.columnCount,
                  showsTitle: !$0.entry.isCarriedOverFromEarlierDay || midnight <= window.lowerBound)
        }
    }
}
