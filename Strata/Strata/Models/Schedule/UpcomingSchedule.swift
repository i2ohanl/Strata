//
//  UpcomingSchedule.swift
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
nonisolated struct UpcomingSchedule: Equatable {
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

        /// When it runs on `day`, in minutes from that day's midnight, cut
        /// to the day. `nil` for a task or an untimed event.
        func minutes(on day: CalendarDate) -> Range<Int>? {
            let start: (CalendarDate, ClockTime), end: (CalendarDate, ClockTime)
            switch block.kind {
            case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
                (start, end) = ((startDate, startTime), (endDate, endTime))
            case let .cloud(time, _):
                (start, end) = ((time.startDate, time.startTime), (time.endDate, time.endTime))
            case .event(.unplaced, _), .task, .note, .todo, .text, .header2, .project:
                return nil
            }
            func minutes(_ point: (CalendarDate, ClockTime)) -> Int {
                point.0.days(since: day) * 24 * 60 + point.1.minutesSinceMidnight
            }
            let from = max(minutes(start), 0)
            return from..<max(from, min(minutes(end), 24 * 60))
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

    /// One line of a day's list under Today or Tomorrow: a task or an
    /// untimed event on its own, or a run of events and clouds.
    enum Row: Identifiable, Equatable {
        case single(Item)
        case run(Run)

        var id: UUID { first.id }

        /// When it starts on its day, as `Item.time` is for one item.
        var time: ClockTime? { first.time }

        private var first: Item {
            switch self {
            case let .single(item): item
            case let .run(run): run.items[0]
            }
        }
    }

    /// Events and clouds on one day that overlap — directly, or through
    /// others in between — drawn side by side on one clock. Most are a
    /// single block. Ones that only touch, one ending as the next starts,
    /// are separate runs.
    struct Run: Equatable {
        /// In the day's list order.
        let items: [Item]
        /// From the first start to the last end, in minutes into the day.
        let minutes: Range<Int>
    }

    /// A day's items gathered into rows: each run where its first item
    /// was, and everything else on its own.
    static func rows(_ items: [Item], on day: CalendarDate) -> [Row] {
        // Walk the spans by start; each joins the run before it if it
        // starts before that run has ended.
        let spans = items
            .compactMap { item in item.minutes(on: day).map { (item: item, minutes: $0) } }
            .sorted { $0.minutes.lowerBound < $1.minutes.lowerBound }
        var runs: [(items: [Item], minutes: Range<Int>)] = []
        for span in spans {
            if let last = runs.last, span.minutes.lowerBound < last.minutes.upperBound {
                runs[runs.count - 1].items.append(span.item)
                runs[runs.count - 1].minutes =
                    last.minutes.lowerBound..<max(last.minutes.upperBound, span.minutes.upperBound)
            } else {
                runs.append(([span.item], span.minutes))
            }
        }

        var rows: [Row] = []
        var drawn = Set<Int>()
        for item in items {
            guard let index = runs.firstIndex(where: { $0.items.contains(item) }) else {
                rows.append(.single(item))
                continue
            }
            guard drawn.insert(index).inserted else { continue }
            rows.append(.run(Run(items: items.filter(runs[index].items.contains),
                                 minutes: runs[index].minutes)))
        }
        return rows
    }

    /// Where the "now" line goes among today's rows: above the first one
    /// that starts after `now`. Untimed items and spans carried over from
    /// earlier days sit above it, and so does anything already started.
    static func nowIndex(in rows: [Row], at now: ClockTime) -> Int {
        rows.firstIndex { row in
            guard let time = row.time else { return false }
            return time > now
        } ?? rows.count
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
