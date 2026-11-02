//
//  RailDayRows.swift
//  Strata
//

import Foundation

nonisolated struct RailDayRows: Equatable {
    enum Row: Identifiable, Equatable {
        case single(PerDayTimelineEntry)
        case overlapGroup(OverlapGroup)

        private var leadingEntry: PerDayTimelineEntry {
            switch self {
            case let .single(entry): entry
            case let .overlapGroup(group): group.leadingEntry
            }
        }

        var id: UUID { leadingEntry.id }

        var startTime: ClockTime? { leadingEntry.startTime }
    }

    struct OverlapGroup: Equatable {
        let entries: [PerDayTimelineEntry]
        let minuteRange: Range<Int>

        var leadingEntry: PerDayTimelineEntry { entries[0] }
    }

    let rows: [Row]

    init(entries: [PerDayTimelineEntry], day: CalendarDate) {
        rows = Self.makeRows(from: entries, on: day)
    }

    func nowLineIndex(at now: ClockTime) -> Int {
        rows.firstIndex { row in
            guard let time = row.startTime else { return false }
            return time > now
        } ?? rows.count
    }

    private static func makeRows(from entries: [PerDayTimelineEntry], on day: CalendarDate) -> [Row] {
        let groups = overlapGroups(of: entries, on: day)
        return entries.compactMap { entry in
            guard let group = groups.first(where: { $0.entries.contains(entry) }) else { return .single(entry) }
            return group.leadingEntry == entry ? .overlapGroup(group) : nil
        }
    }

    private static func overlapGroups(of entries: [PerDayTimelineEntry], on day: CalendarDate) -> [OverlapGroup] {
        let spans = entries
            .compactMap { entry in entry.minuteRange(clippedTo: day).map { (entry: entry, minuteRange: $0) } }
            .sorted { $0.minuteRange.lowerBound < $1.minuteRange.lowerBound }
        var groups: [OverlapGroup] = []
        for span in spans {
            if let last = groups.last, span.minuteRange.lowerBound < last.minuteRange.upperBound {
                let end = max(last.minuteRange.upperBound, span.minuteRange.upperBound)
                groups[groups.count - 1] = OverlapGroup(entries: last.entries + [span.entry],
                                                        minuteRange: last.minuteRange.lowerBound..<end)
            } else {
                groups.append(OverlapGroup(entries: [span.entry], minuteRange: span.minuteRange))
            }
        }
        return groups.map { OverlapGroup(entries: entries.filter($0.entries.contains), minuteRange: $0.minuteRange) }
    }
}
