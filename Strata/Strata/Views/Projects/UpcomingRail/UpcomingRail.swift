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
/// Read-only apart from a task's box and the "+" that asks for a new item
/// to be created. Editing and deleting come later.
struct UpcomingRail: View {
    let blocks: [Block]
    /// The project's stored colour, for anything without its own (§4).
    let projectColor: String?
    var onToggleTask: (Block) -> Void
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
                          items: upcoming.todayItems, dayStyle: .none, clockDay: today,
                          now: now)
                    group("TOMORROW", detail: Self.format(upcoming.tomorrow, "EEEd"),
                          items: upcoming.tomorrowItems, dayStyle: .none,
                          clockDay: upcoming.tomorrow)
                    group("THIS WEEK", detail: "to \(Self.format(upcoming.weekEnd, "EEEd"))",
                          items: upcoming.thisWeekItems, dayStyle: .weekday)

                    if isShowingLater {
                        later(upcoming.laterItems, today: today)
                            .id(Self.laterID)
                    }

                    if !upcoming.laterItems.isEmpty {
                        LaterButton(count: upcoming.laterItems.count, isExpanded: isShowingLater) {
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
    private func group(_ title: String, detail: String, items: [UpcomingSchedule.Item],
                       dayStyle: UpcomingRow.DayStyle, clockDay: CalendarDate? = nil,
                       now: ClockTime? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: title, detail: detail)

            if items.isEmpty {
                Text("Nothing scheduled")
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 4)
            } else {
                ForEach(entries(items, clockDay: clockDay, now: now)) { entry in
                    switch entry {
                    case let .now(time):
                        NowLine(time: time, color: .project(stored: projectColor))
                    case let .row(.single(item)):
                        row(item, dayStyle: dayStyle, height: clockDay.map { _ in
                            UpcomingRow.height(minutes: item.durationMinutes ?? 30)
                        })
                    case let .row(.run(run)):
                        RunRow(run: run, now: now, lineColor: .project(stored: projectColor),
                               color: color(of:))
                    }
                }
            }
        }
    }

    private enum Entry: Identifiable {
        case now(ClockTime)
        case row(UpcomingSchedule.Row)

        var id: String {
            switch self {
            case .now: "now"
            case let .row(row): row.id.uuidString
            }
        }
    }

    /// A group's rows, and the "now" line among them — unless a run is
    /// under way, which marks "now" itself.
    private func entries(_ items: [UpcomingSchedule.Item], clockDay: CalendarDate?, now: ClockTime?) -> [Entry] {
        let rows = clockDay.map { UpcomingSchedule.rows(items, on: $0) } ?? items.map { .single($0) }
        var entries = rows.map(Entry.row)
        if let now, !rows.contains(where: { row in
            guard case let .run(run) = row else { return false }
            return run.minutes.contains(now.minutesSinceMidnight)
        }) {
            entries.insert(.now(now), at: UpcomingSchedule.nowIndex(in: rows, at: now))
        }
        return entries
    }

    /// Everything after this week, split by month.
    private func later(_ items: [UpcomingSchedule.Item], today: CalendarDate) -> some View {
        let months = Dictionary(grouping: items) { MonthKey(year: $0.day.year, month: $0.day.month) }
            .sorted { $0.key < $1.key }

        return VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: "LATER", detail: "")

            ForEach(months, id: \.key) { entry in
                SubLabel(text: monthLabel(entry.key, today: today))
                rows(entry.value, dayStyle: .weekdayAndDate)
            }
        }
    }

    private func rows(_ items: [UpcomingSchedule.Item], dayStyle: UpcomingRow.DayStyle) -> some View {
        ForEach(items) { item in
            row(item, dayStyle: dayStyle)
        }
    }

    private func row(_ item: UpcomingSchedule.Item, dayStyle: UpcomingRow.DayStyle,
                     height: CGFloat? = nil) -> some View {
        UpcomingRow(item: item, color: color(of: item.block), dayStyle: dayStyle,
                    scaledHeight: height, onToggle: { onToggleTask(item.block) })
    }

    /// §4: the block's own colour if set, else the project's, else neutral.
    private func color(of block: Block) -> Color {
        let own: String? = switch block.kind {
        case let .event(_, content): content.color
        case let .task(_, content): content.color
        case let .cloud(_, content): content.color
        case .note, .todo, .text, .header2, .project: nil
        }
        return .project(stored: own ?? projectColor)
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
