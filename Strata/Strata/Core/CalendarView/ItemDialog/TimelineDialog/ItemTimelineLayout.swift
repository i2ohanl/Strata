//
//  ItemTimelineLayout.swift
//  Strata
//

import Foundation

/// Where the new item and everything around it sit in the dialog's timeline.
/// Counted in minutes since the epoch, so it runs past midnight; `y` turns those into points from the dialog's top.
nonisolated struct ItemTimelineLayout: Equatable {
    /// An item of a day or more is drawn against days instead of hours.
    enum Scale { case hours, days }

    struct Piece: Identifiable, Equatable {
        let entry: BlockOnDay
        let minutes: Range<Int>
        let column: Int
        let columnCount: Int
        /// In the columns the new item makes room for.
        let isBesideItem: Bool
        var showsTitle = false

        var id: String { "\(entry.id)-\(entry.day)" }
    }

    static let bandTop: CGFloat = 92
    /// Clear of the date, which sits level with the dialog's tabs.
    static let headerHeight: CGFloat = 66
    static let gutter: CGFloat = 56
    private static let titleHeight: CGFloat = 16
    private static let shortestMinutes = 30
    private static let morning = ClockTime(hour: 8, minute: 0)!

    let scale: Scale
    /// Midnights and, on the hours scale, every hour between.
    let marks: [Int]
    /// Events and clouds.
    let spans: [Piece]
    let tasks: [Piece]
    /// What the item overlaps, in order, when there is no room to name it on the timeline.
    let unnamedOverlaps: [Block]
    /// How long the item is on the timeline; `nil` with no length to draw.
    let itemHeight: CGFloat?
    /// The item's left edge, further in when it makes room for what it overlaps.
    let itemLeading: CGFloat
    /// Where the hours start showing.
    let clockTop: CGFloat

    private let anchorMinute: Int
    private let anchorTop: CGFloat

    init(blocks: [Block], draft: CalendarItemDraft, height: CGFloat) {
        let start = draft.shownStartTime
        let length = draft.isPlacedSpan ? draft.spanMinutes.flatMap { $0 > 0 ? $0 : nil } : nil
        scale = (length ?? 0) >= ClockTime.minutesPerDay ? .days : .hours
        let anchor = draft.startDate.minutesSinceEpoch(at: start ?? Self.morning)
        anchorMinute = anchor
        // With no time, the band sits above the morning.
        anchorTop = start == nil ? Self.bandTop + DialogMetrics.bandHeight + 34 : Self.bandTop
        clockTop = start == nil ? Self.bandTop + DialogMetrics.bandHeight + 8 : Self.headerHeight

        let minuteHeight = Self.minuteHeight(scale)
        let window = (anchor - Int((anchorTop - clockTop) / minuteHeight))
            ..< (anchor + Int((height - anchorTop) / minuteHeight) + 1)
        marks = Self.marks(in: window, scale: scale)

        let item = length.map { anchor..<(anchor + max($0, Self.shortestMinutes)) }
        itemHeight = item.map { CGFloat($0.count) * minuteHeight }

        let days = CalendarPreviewLayout.days(
            from: CalendarDate.dateAndTime(atMinutesSinceEpoch: window.lowerBound).0,
            to: CalendarDate.dateAndTime(atMinutesSinceEpoch: window.upperBound - 1).0)
        let isTask = { (block: Block) in if case .task = block.payload { true } else { false } }
        // Laid out apart, so a task's line runs across the event it falls in.
        var spans = Self.pieces(of: blocks.filter { !isTask($0) }, on: days, in: window, beside: item)
        var tasks = Self.pieces(of: blocks.filter(isTask), on: days, in: window, beside: item)

        let beside = (spans + tasks).filter(\.isBesideItem)
        switch scale {
        case .days:
            itemLeading = Self.gutter + 22
            Self.nameWhatFits(spans: &spans, tasks: &tasks, minuteHeight: minuteHeight)
            unnamedOverlaps = []
        case .hours:
            itemLeading = beside.isEmpty ? Self.gutter : Self.gutter + 88
            let isCrowded = beside.contains { $0.columnCount > 1 }
            let firstMidnight = days[0].adding(days: 1).minutesSinceEpoch(at: ClockTime(hour: 0, minute: 0)!)
            let named = { (piece: Piece) in
                // The part after midnight isn't named again while the part before it shows.
                !(piece.isBesideItem && isCrowded)
                    && (!piece.entry.isCarriedOverFromEarlierDay || piece.minutes.lowerBound < firstMidnight)
            }
            for index in spans.indices { spans[index].showsTitle = named(spans[index]) }
            for index in tasks.indices { tasks[index].showsTitle = named(tasks[index]) }
            unnamedOverlaps = isCrowded
                ? Self.blocks(in: beside, overlapping: anchor..<(anchor + (length ?? 0))) : []
        }
        self.spans = spans
        self.tasks = tasks
    }

    var minuteHeight: CGFloat { Self.minuteHeight(scale) }

    func y(_ minute: Int) -> CGFloat {
        anchorTop + CGFloat(minute - anchorMinute) * minuteHeight
    }

    func height(of piece: Piece) -> CGFloat { CGFloat(piece.minutes.count) * minuteHeight }

    /// Untimed events, then untimed tasks.
    static func untimed(_ blocks: [Block], on day: CalendarDate) -> [Block] {
        CalendarPreviewLayout(blocks: blocks, on: day).untimed.map(\.block)
    }

    // MARK: - Pieces

    /// An hour, or on the days scale a day, is as tall as the band.
    private static func minuteHeight(_ scale: Scale) -> CGFloat {
        DialogMetrics.bandHeight / CGFloat(scale == .days ? ClockTime.minutesPerDay : ClockTime.minutesPerHour)
    }

    private static func marks(in window: Range<Int>, scale: Scale) -> [Int] {
        let step = scale == .days ? ClockTime.minutesPerDay : ClockTime.minutesPerHour
        var first = (window.lowerBound + step - 1) / step * step
        // A day already under way is named too, where the next one's name leaves room.
        if scale == .days, CGFloat(first - window.lowerBound) * minuteHeight(scale) > titleHeight { first -= step }
        return Array(stride(from: first, to: window.upperBound, by: step))
    }

    private static func pieces(of blocks: [Block], on days: [CalendarDate], in window: Range<Int>,
                               beside item: Range<Int>?) -> [Piece] {
        let placed = days.flatMap { day in
            let midnight = day.minutesSinceEpoch(at: ClockTime(hour: 0, minute: 0)!)
            let shown = (window.lowerBound - midnight)..<(window.upperBound - midnight)
            return CalendarPreviewLayout(blocks: blocks, on: day, within: shown.clamped(to: 0..<ClockTime.minutesPerDay))
                .placed.map { placed in
                    let minutes = placed.drawnMinutes
                    return (placed, (midnight + minutes.lowerBound)..<(midnight + minutes.upperBound))
                }
        }
        let besideRanges = item.map { rangesMeeting($0, in: placed.map(\.1)) } ?? []
        return placed.map { placed, minutes in
            Piece(entry: placed.entry, minutes: minutes, column: placed.column, columnCount: placed.columnCount,
                  isBesideItem: besideRanges.contains(minutes))
        }
    }

    /// Whatever shares columns with something beside the item moves over with it.
    private static func rangesMeeting(_ item: Range<Int>, in ranges: [Range<Int>]) -> Set<Range<Int>> {
        var found: Set<Range<Int>> = []
        var edges = [item]
        while let edge = edges.popLast() {
            for range in ranges where range.overlaps(edge) && found.insert(range).inserted { edges.append(range) }
        }
        return found
    }

    private static func blocks(in pieces: [Piece], overlapping item: Range<Int>) -> [Block] {
        var seen: Set<UUID> = []
        return pieces.sorted { $0.minutes.lowerBound < $1.minutes.lowerBound }.map(\.entry.block).filter { block in
            guard overlaps(block, item) else { return false }
            return seen.insert(block.id).inserted
        }
    }

    /// By its own times, not the half hour a short one is drawn at.
    private static func overlaps(_ block: Block, _ item: Range<Int>) -> Bool {
        if case let .task(.placed(date, time, _), _) = block.payload {
            return item.contains(date.minutesSinceEpoch(at: time))
        }
        guard let span = block.timedSpan else { return false }
        let start = span.startDate.minutesSinceEpoch(at: span.startTime)
        return (start..<(start + span.durationMinutes)).overlaps(item)
    }

    /// A day is only as tall as a few names, so one that would land on another is left out.
    private static func nameWhatFits(spans: inout [Piece], tasks: inout [Piece], minuteHeight: CGFloat) {
        var named: Set<UUID> = []
        var free = Int.min
        for piece in (spans + tasks).sorted(by: { $0.minutes.lowerBound < $1.minutes.lowerBound }) {
            guard !piece.isBesideItem, piece.minutes.lowerBound >= free, named.insert(piece.entry.id).inserted
            else { continue }
            free = piece.minutes.lowerBound + Int(titleHeight / minuteHeight)
            if let index = spans.firstIndex(where: { $0.id == piece.id }) { spans[index].showsTitle = true }
            if let index = tasks.firstIndex(where: { $0.id == piece.id }) { tasks[index].showsTitle = true }
        }
    }
}
