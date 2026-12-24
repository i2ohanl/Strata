//
//  ReminderPlanner.swift
//  Strata
//

import Foundation

nonisolated enum ReminderPlanner {
    /// macOS holds at most 64 pending notifications.
    static let maxPending = 60
    private static let secondsPerMinute: TimeInterval = 60

    /// `homeZone` is where an untimed block's reminder time is read, and the fallback for a placed block whose stored zone is unknown.
    static func plan(
        blocks: [Block],
        now: Date,
        policy: some ReminderPolicy,
        homeZone: TimeZone,
        limit: Int = maxPending
    ) -> [PlannedReminder] {
        blocks
            .compactMap { upcomingReminder(for: $0, now: now, policy: policy, homeZone: homeZone) }
            .sorted { ($0.fireDate, $0.id.uuidString) < ($1.fireDate, $1.id.uuidString) }
            .prefix(limit)
            .map { $0 }
    }

    private static func upcomingReminder(
        for block: Block, now: Date, policy: some ReminderPolicy, homeZone: TimeZone
    ) -> PlannedReminder? {
        guard block.archivedAt == nil, block.deletedAt == nil else { return nil }

        let rule = policy.rule(for: block)
        guard rule.isEnabled else { return nil }

        let title: String, verb: String, day: CalendarDate
        let placed: (time: ClockTime, zone: TimeZoneID)?

        switch block.payload {
        case let .event(time, content):
            title = content.title.isEmpty ? "Untitled event" : content.title
            verb = "Starts"
            day = time.startDate
            placed = if case let .placed(_, startTime, _, _, zone) = time { (startTime, zone) } else { nil }

        case let .task(time, content):
            guard !content.done else { return nil }
            title = content.title.isEmpty ? "Untitled task" : content.title
            verb = "Due"
            day = time.date
            placed = if case let .placed(_, time, zone) = time { (time, zone) } else { nil }

        default:
            return nil
        }

        let fireDate: Date, body: String
        if let placed {
            let start = wallClockInstant(day, placed.time, in: placed.zone.timeZone ?? homeZone)
            fireDate = start.addingTimeInterval(-Double(rule.minutesBeforeStart) * secondsPerMinute)
            body = rule.minutesBeforeStart == 0
                ? "\(verb) now"
                : "\(verb) in \(leadTimeText(rule.minutesBeforeStart))"
        } else {
            fireDate = wallClockInstant(day, rule.untimedFireTime, in: homeZone)
            body = verb == "Due" ? "Due today" : "Today"
        }

        guard fireDate > now else { return nil }
        return PlannedReminder(id: block.id, fireDate: fireDate, title: title, body: body)
    }

    /// Built from calendar parts, so a daylight-saving change that day doesn't shift it.
    private static func wallClockInstant(_ date: CalendarDate, _ time: ClockTime, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(
            year: date.year, month: date.month, day: date.day,
            hour: time.hour, minute: time.minute))!
    }

    private static func leadTimeText(_ minutes: Int) -> String {
        minutes % ClockTime.minutesPerHour == 0 && minutes >= ClockTime.minutesPerHour
            ? "\(minutes / ClockTime.minutesPerHour) h" : "\(minutes) min"
    }
}
