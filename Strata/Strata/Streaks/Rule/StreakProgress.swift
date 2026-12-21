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
