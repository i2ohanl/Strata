//
//  CalendarPreviewHoverCard.swift
//  Strata
//

import SwiftUI

struct CalendarPreviewHoverCard: View {
    let entry: BlockOnDay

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
        switch entry.block.payload {
        case let .event(_, content): content.title
        case let .task(_, content): content.title
        case let .cloud(_, content): content.title
        default: ""
        }
    }

    /// "14:30 – 15:30 · 1h" (with dates when it crosses midnight), "Anytime · 30m" for an untimed event,
    /// "Due 14:30" for a task.
    private var timing: String {
        switch entry.block.payload {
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
        default:
            return ""
        }
    }

    private func span(_ startDate: CalendarDate, _ startTime: ClockTime,
                      _ endDate: CalendarDate, _ endTime: ClockTime, approximate: Bool) -> String {
        let minutes = TimedSpan(startDate: startDate, startTime: startTime, endDate: endDate, endTime: endTime)
            .durationMinutes
        let length = (approximate ? "~" : "") + UpcomingRow.duration(minutes: minutes)

        if startDate == endDate {
            return "\(startTime) – \(endTime) · \(length)"
        }
        return "\(Self.day(startDate)) \(startTime) – \(Self.day(endDate)) \(endTime) · \(length)"
    }

    private static func day(_ date: CalendarDate) -> String {
        date.formatted("EEEdMMM")
    }
}
