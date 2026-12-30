//
//  StreakProgress.swift
//  Strata
//

import Foundation

/// Where a streak stands on `today`. An unmarked today never breaks it, since the day isn't over.
nonisolated struct StreakProgress: Equatable, Sendable {
    let count: Int
    /// The last day the next mark can go on before the streak breaks; `nil` when there is no streak to lose.
    let nextDue: CalendarDate?
    let isMarkedToday: Bool

    init(markedDays: Set<CalendarDate>, target: StreakTarget, today: CalendarDate) {
        isMarkedToday = markedDays.contains(today)
        let nextUnsettledDay = isMarkedToday ? today.adding(days: 1) : today

        guard let run = Self.currentRun(markedDays: markedDays, target: target, until: nextUnsettledDay) else {
            count = 0
            nextDue = nil
            return
        }
        count = run.count
        nextDue = Self.lastDayToMark(run, target: target, from: nextUnsettledDay)
    }

    private static func currentRun(
        markedDays: Set<CalendarDate>, target: StreakTarget, until end: CalendarDate
    ) -> StreakRun? {
        guard var day = markedDays.min() else { return nil }
        var run: StreakRun?
        while day < end {
            if markedDays.contains(day) {
                if run == nil { run = StreakRun(firstMarkedDay: day) } else { run?.mark(day) }
            } else if run?.rest(on: day, target: target) == false {
                run = nil
            }
            day = day.adding(days: 1)
        }
        return run
    }

    private static func lastDayToMark(
        _ run: StreakRun, target: StreakTarget, from start: CalendarDate
    ) -> CalendarDate? {
        var run = run
        return (0..<StreakTarget.daysPerWeek)
            .map { start.adding(days: $0) }
            .first { !run.rest(on: $0, target: target) }
    }
}

/// An unbroken run of a streak, followed one day at a time from its first marked day.
private nonisolated struct StreakRun {
    private(set) var count = 0
    private var latestWeek: [(day: CalendarDate, isMarked: Bool)] = []

    init(firstMarkedDay: CalendarDate) {
        mark(firstMarkedDay)
    }

    mutating func mark(_ day: CalendarDate) {
        count += 1
        append(day, isMarked: true)
    }

    /// `false` when this rest day is one too many for any 7-day stretch it falls in, which breaks the run.
    mutating func rest(on day: CalendarDate, target: StreakTarget) -> Bool {
        append(day, isMarked: false)
        var restDays = 0
        for entry in latestWeek.reversed() {
            if !entry.isMarked { restDays += 1 }
            if restDays > target.restDaysAllowed(from: entry.day) { return false }
        }
        return true
    }

    private mutating func append(_ day: CalendarDate, isMarked: Bool) {
        latestWeek.append((day, isMarked))
        latestWeek = latestWeek.suffix(StreakTarget.daysPerWeek)
    }
}
