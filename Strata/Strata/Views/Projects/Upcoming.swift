//
//  Upcoming.swift
//  Strata
//

import Foundation

/// A project's events, tasks and clouds, sorted into the upcoming rail's
/// groups: today, tomorrow, the seven days after that, and everything later.
///
/// "This week" runs from the day after tomorrow to a week after tomorrow,
/// so the three near groups together cover nine days — the wireframe's
/// "Today Sat 26 … This week to Sun 4".
///
/// A span belongs to the first day it overlaps, from today on — §5
/// invariant 4 at the scale of one list: a multi-day event that started
/// yesterday and runs into today is today's, not dropped for starting
/// earlier. Anything wholly in the past isn't upcoming and is left out.
///
/// Unplaced events and tasks — dated, but with no time — go at the top of
/// their day: events first, then tasks, then everything with a time.
nonisolated struct Upcoming: Equatable {
    struct Item: Identifiable, Equatable {
        let block: Block
        /// The day it's listed under: the day it starts, or today for a
        /// span that began earlier and is still going.
        let day: CalendarDate
        /// When on `day` it starts; `nil` for an unplaced event or task, or for a
        /// span continuing from an earlier day.
        let time: ClockTime?

        var id: UUID { block.id }

        /// Where it sits among its day's items: spans carried over from
        /// earlier days, then untimed events, then untimed tasks, then the
        /// rest in time order.
        fileprivate var rank: Int {
            if time != nil { return 3 }
            if isContinuing { return 0 }
            if case .task = block.kind { return 2 }
            return 1
        }

        /// A span listed on a later day than it began.
        var isContinuing: Bool { day != Self.startDate(of: block) }

        /// How long it lasts, start to end — the whole span even when it's
        /// continuing from an earlier day. `nil` for a task: a point has no
        /// length.
        var durationMinutes: Int? {
            switch block.kind {
            case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
                Self.minutes(from: (startDate, startTime), to: (endDate, endTime))
            case let .event(.unplaced(_, durationMinutes), _):
                durationMinutes
            case let .cloud(time, _):
                Self.minutes(from: (time.startDate, time.startTime), to: (time.endDate, time.endTime))
            case .task, .note, .todo, .text, .header2, .project:
                nil
            }
        }

        private static func minutes(from start: (CalendarDate, ClockTime),
                                    to end: (CalendarDate, ClockTime)) -> Int {
            end.0.days(since: start.0) * 24 * 60
                + end.1.minutesSinceMidnight - start.1.minutesSinceMidnight
        }

        fileprivate static func startDate(of block: Block) -> CalendarDate? {
            switch block.kind {
            case let .event(time, _): time.startDate
            case let .task(time, _): time.date
            case let .cloud(time, _): time.startDate
            case .note, .todo, .text, .header2, .project: nil
            }
        }
    }

    let today: CalendarDate
    private(set) var todayItems: [Item] = []
    private(set) var tomorrowItems: [Item] = []
    private(set) var thisWeekItems: [Item] = []
    private(set) var laterItems: [Item] = []

    /// How many task-rows tall a block of this length is drawn under Today
    /// and Tomorrow. Half an hour is one — the height of a task, and the
    /// least anything gets — and it grows with the square root after that,
    /// so each extra hour adds less than the one before: 2h is 2×, 8h is
    /// 4×. Growth stops at 12h (≈4.9×).
    static func heightScale(minutes: Int) -> Double {
        (Double(min(max(minutes, 30), 12 * 60)) / 30).squareRoot()
    }

    /// Where the "now" line goes among today's items: above the first one
    /// that starts after `now`. Untimed items and spans carried over from
    /// earlier days sit above it, and so does anything already started.
    static func nowIndex(in items: [Item], at now: ClockTime) -> Int {
        items.firstIndex { item in
            guard let time = item.time else { return false }
            return time > now
        } ?? items.count
    }

    /// How much of an event or cloud has gone by at `now` on `today`: from
    /// 0 at its start to 1 once it has ended. `nil` before it starts, or
    /// when it has no clock span (a task, an untimed event). A span carried
    /// over from an earlier day counts from when it really began.
    static func elapsed(of item: Item, at now: ClockTime, today: CalendarDate) -> Double? {
        let start: (CalendarDate, ClockTime), end: (CalendarDate, ClockTime)
        switch item.block.kind {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            (start, end) = ((startDate, startTime), (endDate, endTime))
        case let .cloud(time, _):
            (start, end) = ((time.startDate, time.startTime), (time.endDate, time.endTime))
        case .event(.unplaced, _), .task, .note, .todo, .text, .header2, .project:
            return nil
        }
        func minutesIntoToday(_ point: (CalendarDate, ClockTime)) -> Int {
            point.0.days(since: today) * 24 * 60 + point.1.minutesSinceMidnight
        }
        let (from, to, at) = (minutesIntoToday(start), minutesIntoToday(end), now.minutesSinceMidnight)
        guard from <= at else { return nil }
        return min(Double(at - from) / Double(to - from), 1)
    }

    var tomorrow: CalendarDate { today.adding(days: 1) }
    /// The last day of "this week".
    var weekEnd: CalendarDate { today.adding(days: 8) }

    init(blocks: [Block], today: CalendarDate) {
        self.today = today

        let items = blocks
            .compactMap { Self.item($0, today: today) }
            .enumerated()
            // Day, then untimed events, untimed tasks, and timed things by
            // time; ties keep the order they came in.
            .sorted { a, b in
                let ka = (a.element.day, a.element.rank, a.element.time?.minutesSinceMidnight ?? 0, a.offset)
                let kb = (b.element.day, b.element.rank, b.element.time?.minutesSinceMidnight ?? 0, b.offset)
                return ka < kb
            }
            .map(\.element)

        for item in items {
            switch item.day {
            case today: todayItems.append(item)
            case tomorrow: tomorrowItems.append(item)
            case ...weekEnd: thisWeekItems.append(item)
            default: laterItems.append(item)
            }
        }
    }

    private static func item(_ block: Block, today: CalendarDate) -> Item? {
        switch block.kind {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            span(block, startDate, startTime, endDate, endTime, today: today)
        case let .event(.unplaced(startDate, _), _):
            startDate < today ? nil : Item(block: block, day: startDate, time: nil)
        case let .task(.placed(date, time, _), _):
            date < today ? nil : Item(block: block, day: date, time: time)
        case let .task(.unplaced(date), _):
            date < today ? nil : Item(block: block, day: date, time: nil)
        case let .cloud(time, _):
            span(block, time.startDate, time.startTime, time.endDate, time.endTime, today: today)
        case .note, .todo, .text, .header2, .project:
            nil
        }
    }

    /// Past when it ends at or before the start of today.
    private static func span(_ block: Block,
                             _ startDate: CalendarDate, _ startTime: ClockTime,
                             _ endDate: CalendarDate, _ endTime: ClockTime,
                             today: CalendarDate) -> Item? {
        if endDate < today || (endDate == today && endTime.minutesSinceMidnight == 0) { return nil }
        if startDate >= today { return Item(block: block, day: startDate, time: startTime) }
        return Item(block: block, day: today, time: nil)
    }
}
