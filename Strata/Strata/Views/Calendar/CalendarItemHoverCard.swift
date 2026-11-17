//
//  CalendarItemHoverCard.swift
//  Strata
//

import SwiftUI

/// Read-only details of an event, task or cloud, shown on hover where its row is too small to say it all.
struct CalendarItemHoverCard: View {
    private static let maxWidth: CGFloat = 280
    private static let notesLineLimit = 4

    let entry: BlockOnDay
    let project: ProjectContent?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.block.calendarTitle)
                    .font(.headline)
                    .strikethrough(isDone)
                Text(timing)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            if let project {
                Label {
                    Text(project.title)
                } icon: {
                    Circle().fill(Color(stored: project.color)).frame(width: 8, height: 8)
                }
                .font(.callout)
            }

            if let location = details.location {
                Label(location, systemImage: "mappin.and.ellipse")
                    .font(.callout)
            }

            if let notes = details.notes {
                Text(notes)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(Self.notesLineLimit)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: Self.maxWidth, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var isDone: Bool {
        if case let .task(_, content) = entry.block.payload { content.done } else { false }
    }

    private var details: (location: String?, notes: String?) {
        let (location, notes): (String?, String?) = switch entry.block.payload {
        case let .event(_, content): (content.location, content.description)
        case let .cloud(_, content): (content.location, content.description)
        case let .task(_, content): (nil, content.description)
        default: (nil, nil)
        }
        return (location?.trimmedOrNil, notes?.trimmedOrNil)
    }

    /// "Wed, 4 Nov · 14:30 – 15:30 · 1h" (both dates when it crosses midnight), "Wed, 4 Nov · Anytime · 30m"
    /// for an untimed event, "Wed, 4 Nov · Due 14:30 · Done" for a task.
    private var timing: String {
        switch entry.block.payload {
        case let .event(.placed(startDate, startTime, endDate, endTime, _), _):
            return span(startDate, startTime, endDate, endTime, approximate: false)
        case let .event(.unplaced(startDate, minutes), _):
            return "\(Self.day(startDate)) · Anytime · \(UpcomingRow.duration(minutes: minutes))"
        case let .cloud(time, _):
            return span(time.startDate, time.startTime, time.endDate, time.endTime, approximate: true)
        case let .task(.placed(date, time, _), content):
            return "\(Self.day(date)) · Due \(time)" + (content.done ? " · Done" : "")
        case let .task(.unplaced(date), content):
            return "\(Self.day(date)) · Due any time" + (content.done ? " · Done" : "")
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
            return "\(Self.day(startDate)) · \(startTime) – \(endTime) · \(length)"
        }
        return "\(Self.day(startDate)) \(startTime) – \(Self.day(endDate)) \(endTime) · \(length)"
    }

    private static func day(_ date: CalendarDate) -> String {
        date.formatted("EEEdMMM")
    }
}
