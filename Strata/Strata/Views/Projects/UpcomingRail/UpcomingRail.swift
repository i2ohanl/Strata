//
//  UpcomingRail.swift
//  Strata
//

import SwiftUI

struct UpcomingRail: View {
    let blocks: [Block]
    let projectColor: String?
    var onToggleTask: (Block) -> Void
    var onSelect: (Block) -> Void
    var onAdd: () -> Void

    @State private var isShowingLater = false

    // Redrawn each minute; "today" and "now" read from one tick, so the "now" line
    // can't disagree with which day is today.
    var body: some View {
        TimelineView(.everyMinute) { context in
            rail(today: CalendarDate(context.date), now: ClockTime(context.date))
        }
    }

    private func rail(today: CalendarDate, now: ClockTime) -> some View {
        let groups = RailTimelineGroups(blocks: blocks, today: today)

        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("UPCOMING")
                            .font(.caption.weight(.bold))
                            .tracking(1)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(action: onAdd) {
                            Image(systemName: "plus")
                                .font(.body.weight(.semibold))
                        }
                        .buttonStyle(IconButtonStyle())
                        .padding(.trailing, -IconButtonStyle.glyphInset)
                        .help("New event, task or cloud")
                        .accessibilityLabel("New calendar item")
                    }

                    group("TODAY", detail: today.formatted("EEEd"),
                          entries: groups.todayEntries, dayStyle: .none, clockDay: today,
                          passage: DayPassage(today: today, now: now))
                    group("TOMORROW", detail: groups.tomorrow.formatted("EEEd"),
                          entries: groups.tomorrowEntries, dayStyle: .none,
                          clockDay: groups.tomorrow)
                    group("THIS WEEK", detail: "to \(groups.thisWeekLastDay.formatted("EEEd"))",
                          entries: groups.thisWeekEntries, dayStyle: .weekday)

                    if isShowingLater {
                        later(groups.laterEntries, today: today)
                            .id(Self.laterID)
                    }

                    if !groups.laterEntries.isEmpty {
                        LaterButton(count: groups.laterEntries.count, isExpanded: isShowingLater) {
                            isShowingLater.toggle()
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .onChange(of: isShowingLater) { _, isShowing in
                guard isShowing else { return }
                withAnimation { proxy.scrollTo(Self.laterID, anchor: .top) }
            }
        }
    }

    private static let laterID = "later"

    private func group(_ title: String, detail: String, entries: [BlockOnDay],
                       dayStyle: UpcomingRow.DayStyle, clockDay: CalendarDate? = nil,
                       passage: DayPassage? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: title, detail: detail)

            if entries.isEmpty {
                Text("Nothing scheduled")
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 4)
            } else {
                ForEach(lines(entries, clockDay: clockDay, now: passage?.now)) { line in
                    switch line {
                    case let .now(time):
                        NowLine(time: time, color: Color(stored: projectColor))
                    case let .row(.single(entry)):
                        row(entry, dayStyle: dayStyle, height: clockDay.map { _ in
                            UpcomingRow.height(minutes: entry.durationMinutes ?? RailScale.minutesPerTaskRow)
                        })
                    case let .row(.overlapGroup(group)):
                        OverlapGroupRow(group: group, passage: passage, lineColor: Color(stored: projectColor),
                                        color: { $0.displayColor(projectColor: projectColor) }, onSelect: onSelect)
                    }
                }
            }
        }
    }

    private enum Line: Identifiable {
        case now(ClockTime)
        case row(RailDayRows.Row)

        var id: String {
            switch self {
            case .now: "now"
            case let .row(row): row.id.uuidString
            }
        }
    }

    /// An overlap group that is under way marks "now" itself, so no separate line is added.
    private func lines(_ entries: [BlockOnDay], clockDay: CalendarDate?, now: ClockTime?) -> [Line] {
        guard let clockDay else { return entries.map { .row(.single($0)) } }
        let dayRows = RailDayRows(entries: entries, day: clockDay)
        var lines = dayRows.rows.map(Line.row)
        if let now, !dayRows.rows.contains(where: { row in
            guard case let .overlapGroup(group) = row else { return false }
            return group.minuteRange.contains(now.minutesSinceMidnight)
        }) {
            lines.insert(.now(now), at: dayRows.nowLineIndex(at: now))
        }
        return lines
    }

    private func later(_ entries: [BlockOnDay], today: CalendarDate) -> some View {
        let months = Dictionary(grouping: entries) { MonthKey(year: $0.day.year, month: $0.day.month) }
            .sorted { $0.key < $1.key }

        return VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: "LATER", detail: "")

            ForEach(months, id: \.key) { month in
                SubLabel(text: monthLabel(month.key, today: today))
                rows(month.value, dayStyle: .weekdayAndDate)
            }
        }
    }

    private func rows(_ entries: [BlockOnDay], dayStyle: UpcomingRow.DayStyle) -> some View {
        ForEach(entries) { entry in
            row(entry, dayStyle: dayStyle)
        }
    }

    private func row(_ entry: BlockOnDay, dayStyle: UpcomingRow.DayStyle,
                     height: CGFloat? = nil) -> some View {
        UpcomingRow(entry: entry, color: entry.block.displayColor(projectColor: projectColor), dayStyle: dayStyle,
                    clockHeight: height, onToggle: { onToggleTask(entry.block) },
                    onSelect: { onSelect(entry.block) })
    }

    private func monthLabel(_ month: MonthKey, today: CalendarDate) -> String {
        let first = CalendarDate(year: month.year, month: month.month, day: 1)!
        let template = month.year == today.year ? "MMM" : "MMMyyyy"
        return first.formatted(template).uppercased()
    }
}

private struct MonthKey: Hashable, Comparable {
    let year: Int
    let month: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}
