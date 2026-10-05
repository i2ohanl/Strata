//
//  CalendarPreviewHoverCard.swift
//  Strata
//

import SwiftUI

/// The small popup over a block in the popup's calendar preview: its whole name,
/// which the narrow rows cut short, and when it is.
struct CalendarPreviewHoverCard: View {
    let item: UpcomingSchedule.Item

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
            Text(timing)
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .fixedSize()
    }

    private var title: String {
        switch item.block.kind {
        case let .event(_, content): content.title
        case let .task(_, content): content.title
        case let .cloud(_, content): content.title
        case .note, .todo, .text, .header2, .project: ""
        }
    }

    /// "14:30 – 15:30 · 1h", with the dates when it crosses midnight;
    /// "Anytime · 30m" for an untimed event; "Due 14:30" for a task.
    private var timing: String {
        switch item.block.kind {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            return span(startDate, startTime, endDate, endTime, approximate: false)
        case let .event(.unplaced(_, minutes), _):
            return "Anytime · \(UpcomingRow.duration(minutes: minutes))"
        case let .cloud(time, _):
            return span(time.startDate, time.startTime, time.endDate, time.endTime, approximate: true)
        case let .task(.placed(_, time, _), _):
            return "Due \(time)"
        case .task(.unplaced, _):
            return "Due any time"
        case .note, .todo, .text, .header2, .project:
            return ""
        }
    }

    private func span(_ startDate: CalendarDate, _ startTime: ClockTime,
                      _ endDate: CalendarDate, _ endTime: ClockTime, approximate: Bool) -> String {
        let minutes = endDate.days(since: startDate) * 24 * 60
            + endTime.minutesSinceMidnight - startTime.minutesSinceMidnight
        let length = (approximate ? "~" : "") + UpcomingRow.duration(minutes: minutes)

        if startDate == endDate {
            return "\(startTime) – \(endTime) · \(length)"
        }
        return "\(Self.day(startDate)) \(startTime) – \(Self.day(endDate)) \(endTime) · \(length)"
    }

    private static func day(_ date: CalendarDate) -> String {
        UpcomingRail.format(date, "EEEdMMM")
    }
}
