//
//  UpcomingRail.swift
//  Strata
//

import SwiftUI

/// The right half of a project page: its events, tasks and clouds in three
/// fixed groups — Today, Tomorrow, This week — with everything after that
/// behind a button at the end. The rail scrolls on its own; the page beside
/// it stays put.
///
/// Apart from a task's box and the "+" that asks for a new item to be
/// created, it only reports a click on a row; opening the item to edit or
/// delete it is the page's.
struct UpcomingRail: View {
    let blocks: [Block]
    /// The project's stored colour, for anything without its own (§4).
    let projectColor: String?
    var onToggleTask: (Block) -> Void
    /// A row was clicked, to open the item.
    var onSelect: (Block) -> Void
    var onAdd: () -> Void

    @State private var isShowingLater = false

    // Redrawn each minute, and "today" and "now" both read from that one
    // tick, so the "now" line keeps moving and "today" moves at midnight
    // with it — the two can't disagree.
    var body: some View {
        TimelineView(.everyMinute) { context in
            rail(today: CalendarDate(context.date), now: ClockTime(context.date))
        }
    }

    private func rail(today: CalendarDate, now: ClockTime) -> some View {
        let upcoming = UpcomingSchedule(blocks: blocks, today: today)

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
                        .buttonStyle(.borderless)
                        .help("New event, task or cloud")
                        .accessibilityLabel("New calendar item")
                    }

                    group("TODAY", detail: Self.format(today, "EEEd"),
                          entries: upcoming.todayEntries, dayStyle: .none, clockDay: today,
                          now: now)
                    group("TOMORROW", detail: Self.format(upcoming.tomorrow, "EEEd"),
                          entries: upcoming.tomorrowEntries, dayStyle: .none,
                          clockDay: upcoming.tomorrow)
                    group("THIS WEEK", detail: "to \(Self.format(upcoming.thisWeekLastDay, "EEEd"))",
                          entries: upcoming.thisWeekEntries, dayStyle: .weekday)

                    if isShowingLater {
                        later(upcoming.laterEntries, today: today)
                            .id(Self.laterID)
                    }

                    if !upcoming.laterEntries.isEmpty {
                        LaterButton(count: upcoming.laterEntries.count, isExpanded: isShowingLater) {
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

    /// A group of rows. With a `clockDay`, its events and clouds are as
    /// tall as they are long, laid on that day's clock; without one each
    /// is two lines.
    private func group(_ title: String, detail: String, entries: [PerDayTimelineEntry],
                       dayStyle: UpcomingRow.DayStyle, clockDay: CalendarDate? = nil,
                       now: ClockTime? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: title, detail: detail)

            if entries.isEmpty {
                Text("Nothing scheduled")
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 4)
            } else {
                ForEach(lines(entries, clockDay: clockDay, now: now)) { line in
                    switch line {
                    case let .now(time):
                        NowLine(time: time, color: Color(stored: projectColor))
                    case let .row(.single(entry)):
                        row(entry, dayStyle: dayStyle, height: clockDay.map { _ in
                            UpcomingRow.height(minutes: entry.durationMinutes ?? 30)
                        })
                    case let .row(.overlapGroup(group)):
                        OverlapGroupRow(group: group, now: now, lineColor: Color(stored: projectColor),
                                        color: color(of:), onSelect: onSelect)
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

    /// A group's rows, and the "now" line among them — unless an overlap group is
    /// under way, which marks "now" itself.
    private func lines(_ entries: [PerDayTimelineEntry], clockDay: CalendarDate?, now: ClockTime?) -> [Line] {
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

    /// Everything after this week, split by month.
    private func later(_ entries: [PerDayTimelineEntry], today: CalendarDate) -> some View {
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

    private func rows(_ entries: [PerDayTimelineEntry], dayStyle: UpcomingRow.DayStyle) -> some View {
        ForEach(entries) { entry in
            row(entry, dayStyle: dayStyle)
        }
    }

    private func row(_ entry: PerDayTimelineEntry, dayStyle: UpcomingRow.DayStyle,
                     height: CGFloat? = nil) -> some View {
        UpcomingRow(entry: entry, color: color(of: entry.block), dayStyle: dayStyle,
                    scaledHeight: height, onToggle: { onToggleTask(entry.block) },
                    onSelect: { onSelect(entry.block) })
    }

    /// §4: the block's own colour if set, else the project's, else neutral.
    private func color(of block: Block) -> Color {
        Color(stored: block.ownColor ?? projectColor)
    }

    /// "OCT", with the year added when it isn't this one.
    private func monthLabel(_ month: MonthKey, today: CalendarDate) -> String {
        let first = CalendarDate(year: month.year, month: month.month, day: 1)!
        let template = month.year == today.year ? "MMM" : "MMMyyyy"
        return Self.format(first, template).uppercased()
    }

    /// A date written with a localized template — `"EEEd"` is "Mon 28".
    static func format(_ date: CalendarDate, _ template: String) -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date.startOfDay())
    }
}

private struct MonthKey: Hashable, Comparable {
    let year: Int
    let month: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}
