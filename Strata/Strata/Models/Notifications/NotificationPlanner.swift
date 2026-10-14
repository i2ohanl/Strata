//
//  NotificationPlanner.swift
//  Strata
//

import Foundation

/// Works out which notifications should be pending, from the blocks alone.
///
/// Pure: the same blocks, clock and settings always give the same list, so
/// the caller can recompute after any change and make the system match,
/// rather than tracking each edit. Only events and tasks are considered;
/// whether one is reminded about, and when, is the settings' call.
///
/// A reminder whose time has passed is dropped, not fired late. The nearest
/// `limit` are kept because the system holds at most 64 pending requests.
nonisolated enum NotificationPlanner {
    static let defaultLimit = 60

    /// - Parameters:
    ///   - homeZone: the zone an untimed block's `untimedAt` is read in —
    ///     untimed blocks carry no zone of their own. Also the fallback for a
    ///     placed block whose stored zone this system doesn't know.
    ///
    /// A block's own `archivedAt` is honoured here; one archived through an
    /// ancestor (§5) is the caller's to leave out.
    static func plan(
        blocks: [Block],
        now: Date,
        settings: some NotificationSettings,
        homeZone: TimeZone,
        limit: Int = defaultLimit
    ) -> [PlannedNotification] {
        blocks
            .compactMap { plan($0, now: now, settings: settings, homeZone: homeZone) }
            .sorted { ($0.fireDate, $0.id.uuidString) < ($1.fireDate, $1.id.uuidString) }
            .prefix(limit)
            .map { $0 }
    }

    private static func plan(
        _ block: Block, now: Date, settings: some NotificationSettings, homeZone: TimeZone
    ) -> PlannedNotification? {
        guard block.archivedAt == nil, block.deletedAt == nil else { return nil }

        let rule = settings.rule(for: block)
        guard rule.isEnabled else { return nil }

        let title: String, verb: String, day: CalendarDate
        let placed: (time: ClockTime, zone: TimeZoneID)?

        switch block.kind {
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

        case .cloud, .note, .todo, .text, .header2, .project:
            return nil
        }

        let fireDate: Date, body: String
        if let placed {
            let zone = placed.zone.timeZone ?? homeZone
            let start = instant(day, placed.time, in: zone)
            fireDate = start.addingTimeInterval(-Double(rule.leadMinutes) * 60)
            body = rule.leadMinutes == 0 ? "\(verb) now" : "\(verb) in \(duration(rule.leadMinutes))"
        } else {
            fireDate = instant(day, rule.untimedAt, in: homeZone)
            body = verb == "Due" ? "Due today" : "Today"
        }

        guard fireDate > now else { return nil }
        return PlannedNotification(id: block.id, fireDate: fireDate, title: title, body: body)
    }

    /// The moment `time` on `date` happens in `zone`. Built from wall-clock
    /// parts, not by adding minutes to midnight, so a daylight-saving change
    /// between the two doesn't shift it.
    private static func instant(_ date: CalendarDate, _ time: ClockTime, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(
            year: date.year, month: date.month, day: date.day,
            hour: time.hour, minute: time.minute))!
    }

    private static func duration(_ minutes: Int) -> String {
        minutes % 60 == 0 && minutes >= 60 ? "\(minutes / 60) h" : "\(minutes) min"
    }
}
