//
//  UpcomingRail.swift
//  Strata
//

import AppKit
import Combine
import SwiftUI

/// The right half of a project page: its events, tasks and clouds in three
/// fixed groups — Today, Tomorrow, This week — with everything after that
/// behind a button at the end. The rail scrolls on its own; the page beside
/// it stays put.
///
/// Read-only apart from a task's box. Creating and deleting come later.
struct UpcomingRail: View {
    let blocks: [Block]
    /// The project's stored colour, for anything without its own (§4).
    let projectColor: String?
    var onToggleTask: (Block) -> Void

    @State private var today = CalendarDate(Date())
    @State private var isShowingLater = false

    var body: some View {
        let upcoming = Upcoming(blocks: blocks, today: today)

        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("UPCOMING")
                        .font(.caption.weight(.bold))
                        .tracking(1)
                        .foregroundStyle(.secondary)

                    // Redrawn each minute so the "now" line keeps moving.
                    TimelineView(.everyMinute) { context in
                        group("TODAY", detail: Self.format(today, "EEEd"),
                              items: upcoming.todayItems, dayStyle: .none, layout: .scaled,
                              now: ClockTime(context.date))
                    }
                    group("TOMORROW", detail: Self.format(upcoming.tomorrow, "EEEd"),
                          items: upcoming.tomorrowItems, dayStyle: .none, layout: .scaled)
                    group("THIS WEEK", detail: "to \(Self.format(upcoming.weekEnd, "EEEd"))",
                          items: upcoming.thisWeekItems, dayStyle: .weekday, layout: .fixed)

                    if isShowingLater {
                        later(upcoming.laterItems)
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
        // "Today" moves at midnight even if nothing else on the page does.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .receive(on: RunLoop.main)) { _ in
            today = CalendarDate(Date())
        }
    }

    private static let laterID = "later"

    private func group(_ title: String, detail: String, items: [Upcoming.Item],
                       dayStyle: UpcomingRow.DayStyle, layout: UpcomingRow.Layout,
                       now: ClockTime? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: title, detail: detail)

            if items.isEmpty {
                Text("Nothing scheduled")
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 4)
            } else {
                ForEach(entries(items, now: now)) { entry in
                    switch entry {
                    case let .now(time):
                        NowLine(time: time, color: .project(stored: projectColor))
                    case let .item(item, elapsed):
                        row(item, dayStyle: dayStyle, layout: layout, elapsed: elapsed)
                    }
                }
            }
        }
    }

    private enum Entry: Identifiable {
        case now(ClockTime)
        case item(Upcoming.Item, elapsed: Double?)

        var id: String {
            switch self {
            case .now: "now"
            case let .item(item, _): item.id.uuidString
            }
        }
    }

    /// A group's items and where "now" is among them.
    ///
    /// Each event or cloud carries how much of it has gone by, which its
    /// row hatches in: part of a running one — halfway through a meeting
    /// is halfway down its block — and all of one that's over. A running
    /// block already shows where you are, so the "now" line between rows
    /// is only drawn when nothing is running.
    private func entries(_ items: [Upcoming.Item], now: ClockTime?) -> [Entry] {
        guard let now else { return items.map { .item($0, elapsed: nil) } }

        let elapsed = items.map { Upcoming.elapsed(of: $0, at: now, today: today) }
        var entries: [Entry] = items.indices.map { .item(items[$0], elapsed: elapsed[$0]) }
        if !elapsed.contains(where: { $0.map { $0 < 1 } ?? false }) {
            entries.insert(.now(now), at: Upcoming.nowIndex(in: items, at: now))
        }
        return entries
    }

    /// Everything after this week, split by month.
    private func later(_ items: [Upcoming.Item]) -> some View {
        let months = Dictionary(grouping: items) { MonthKey(year: $0.day.year, month: $0.day.month) }
            .sorted { $0.key < $1.key }

        return VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: "LATER", detail: "")

            ForEach(months, id: \.key) { entry in
                SubLabel(text: monthLabel(entry.key))
                rows(entry.value, dayStyle: .weekdayAndDate, layout: .fixed)
            }
        }
    }

    private func rows(_ items: [Upcoming.Item], dayStyle: UpcomingRow.DayStyle,
                      layout: UpcomingRow.Layout) -> some View {
        ForEach(items) { item in
            row(item, dayStyle: dayStyle, layout: layout)
        }
    }

    private func row(_ item: Upcoming.Item, dayStyle: UpcomingRow.DayStyle,
                     layout: UpcomingRow.Layout, elapsed: Double? = nil) -> some View {
        UpcomingRow(item: item, color: color(of: item.block), dayStyle: dayStyle,
                    layout: layout, elapsed: elapsed, onToggle: { onToggleTask(item.block) })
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
    private func monthLabel(_ month: MonthKey) -> String {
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

/// A small caption inside a group: a month under Later.
private struct SubLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
    }
}

private struct GroupHeader: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                Spacer()
                Text(detail)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            Divider()
        }
        .padding(.bottom, 2)
    }
}

/// One event, task or cloud. An event is a tinted block with a bar down its
/// edge; a cloud is a paler band with rounded ends; a task is a bare line
/// with a box, the way a todo is.
///
/// Events and clouds carry their length under the title. Under Today and
/// Tomorrow they're as tall as `Upcoming.heightScale` says, and the room
/// that makes holds the length, then the location, then the description,
/// for as many lines as fit — the rest is left off. Further out every one
/// is two lines: title, then length. The column on the right is only ever
/// a day or a time.
private struct UpcomingRow: View {
    /// How much of the day the time label repeats: nothing under Today or
    /// Tomorrow, the weekday under This week, weekday and date under Later.
    enum DayStyle {
        case none
        case weekday
        case weekdayAndDate
    }

    /// Whether an event or cloud's height follows its length.
    enum Layout {
        case scaled
        case fixed
    }

    let item: Upcoming.Item
    let color: Color
    let dayStyle: DayStyle
    let layout: Layout
    /// How much of it has gone by, 0 to 1, hatched in from the top.
    var elapsed: Double?
    var onToggle: () -> Void

    @State private var isBoxHovered = false

    // Measured from the fonts the rows use, so the line count is what
    // actually fits.
    private static let titleLine = NSLayoutManager().defaultLineHeight(
        for: .systemFont(ofSize: NSFont.systemFontSize))
    private static let detailLine = NSLayoutManager().defaultLineHeight(
        for: .preferredFont(forTextStyle: .caption1))
    private static let topPadding: CGFloat = 6
    /// Details may run closer to the bottom edge than the title does.
    private static let bottomPadding: CGFloat = 4

    /// One task row — and half an hour, the least an event or cloud gets.
    static let baseHeight = (topPadding + titleLine + topPadding).rounded(.up)

    var body: some View {
        switch item.block.kind {
        // An untimed event is a faint tint with its title in the project's
        // colour, so it reads as free of the clock — not as something
        // that's been and gone.
        case let .event(time, content):
            block(title: content.title, weight: .semibold, time: eventTime(time),
                  duration: item.durationMinutes.map(Self.duration(minutes:)),
                  location: content.location, description: content.description,
                  textColor: time.isPlaced ? nil : color)
                .padding(.leading, 11)
                .padding(.trailing, 8)
                .frame(height: height, alignment: .top)
                .background(alignment: .top) { hatch }
                .background(color.opacity(time.isPlaced ? 0.3 : 0.08))
                .overlay(alignment: .leading) {
                    Rectangle().fill(color).frame(width: 3)
                }
                .overlay(alignment: .top) { nowStubs }

        case let .cloud(time, content):
            block(title: content.title, weight: .regular, time: cloudTime(time),
                  duration: item.durationMinutes.map { "~" + Self.duration(minutes: $0) },
                  location: content.location, description: content.description)
                .padding(.horizontal, 12)
                .frame(height: height, alignment: .top)
                .background(alignment: .top) { hatch }
                .background(color.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: Self.baseHeight / 2))
                .overlay(alignment: .top) { nowStubs }

        case let .task(_, content):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Button(action: onToggle) {
                    // Brightens under the pointer, as a todo's box does.
                    Image(systemName: content.done ? "checkmark.square.fill" : "square")
                        .foregroundStyle(color.opacity(isBoxHovered ? 1 : 0.65))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { isBoxHovered = $0 }
                .accessibilityLabel(content.title)
                .accessibilityValue(content.done ? "Done" : "Not done")

                Text(content.title)
                    .strikethrough(content.done)
                    .foregroundStyle(content.done ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                label(join(day, item.time?.description))
            }
            .padding(.horizontal, 8)
            .frame(height: Self.baseHeight)

        case .note, .todo, .text, .header2, .project:
            EmptyView()
        }
    }

    /// The title line, with the time at its right, then the detail lines.
    private func block(title: String, weight: Font.Weight, time: String?,
                       duration: String?, location: String?, description: String?,
                       textColor: Color? = nil) -> some View {
        let lines = detailLines(duration: duration, location: location, description: description)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .fontWeight(weight)
                    .foregroundStyle(textColor.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                label(time)
            }
            .frame(height: Self.titleLine)

            ForEach(lines.indices, id: \.self) { index in
                let line = lines[index]
                Text(line.text)
                    .font(.caption)
                    .foregroundStyle(line.isDescription ? .tertiary : .secondary)
                    .lineLimit(line.lineLimit)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.top, Self.topPadding)
    }

    private struct DetailLine {
        let text: String
        var isDescription = false
        var lineLimit = 1
    }

    /// Duration, location, description, in that order, cut to the lines
    /// the row has room for. The description gets every line left over.
    private func detailLines(duration: String?, location: String?, description: String?) -> [DetailLine] {
        var room = switch layout {
        case .fixed: 1
        case .scaled: Int(((height - Self.topPadding - Self.titleLine - Self.bottomPadding)
                           / Self.detailLine).rounded(.down))
        }
        var lines: [DetailLine] = []
        if let duration, room > 0 {
            lines.append(DetailLine(text: duration))
            room -= 1
        }
        guard layout == .scaled else { return lines }
        if let location, !location.isEmpty, room > 0 {
            lines.append(DetailLine(text: location))
            room -= 1
        }
        if let description, !description.isEmpty, room > 0 {
            lines.append(DetailLine(text: description, isDescription: true, lineLimit: room))
        }
        return lines
    }

    private var height: CGFloat {
        switch layout {
        case .fixed:
            (Self.topPadding + Self.titleLine + Self.detailLine + Self.bottomPadding).rounded(.up)
        case .scaled:
            (Self.baseHeight * Upcoming.heightScale(minutes: item.durationMinutes ?? 30)).rounded()
        }
    }

    /// While it's running, the "now" line carries on either side of it —
    /// ──|block|── — level with where the hatching stops, out in the
    /// rail's margins so it never crosses the block.
    @ViewBuilder
    private var nowStubs: some View {
        if let elapsed, elapsed < 1 {
            HStack(spacing: 0) {
                Rectangle().fill(color).frame(width: Self.stubLength, height: 1.5)
                Spacer()
                Rectangle().fill(color).frame(width: Self.stubLength, height: 1.5)
            }
            .padding(.horizontal, -Self.stubLength)
            .offset(y: height * elapsed - 0.75)
            .accessibilityHidden(true)
        }
    }

    /// Fits inside the rail's 16pt side margins.
    private static let stubLength: CGFloat = 12

    /// The part that has gone by, hatched over the tint and under the
    /// words.
    @ViewBuilder
    private var hatch: some View {
        if let elapsed, elapsed > 0 {
            Hatching(color: color.opacity(0.5))
                .frame(height: height * elapsed)
        }
    }

    @ViewBuilder
    private func label(_ text: String?) -> some View {
        if let text, !text.isEmpty {
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    /// An event's start, or — when it began on an earlier day — when it
    /// began, since there's no start today to show. An untimed event says
    /// "Anytime" where the time would be.
    private func eventTime(_ time: EventTime) -> String? {
        switch time {
        case let .placed(startDate, startTime, _, _, _):
            if item.isContinuing {
                return "since \(UpcomingRail.format(startDate, "EEEd"))"
            }
            return join(day, startTime.description)
        case .unplaced:
            return join(day, "Anytime")
        }
    }

    private func cloudTime(_ time: CloudTime) -> String {
        if item.isContinuing {
            return "since \(UpcomingRail.format(time.startDate, "EEEd"))"
        }
        return join(day, time.startTime.description)
    }

    /// The day part of the label, as `dayStyle` asks.
    private var day: String? {
        switch dayStyle {
        case .none: nil
        case .weekday: UpcomingRail.format(item.day, "EEE")
        case .weekdayAndDate: UpcomingRail.format(item.day, "EEEd")
        }
    }

    private func join(_ parts: String?...) -> String {
        parts.compactMap { $0 }.joined(separator: " · ")
    }

    /// A length: "4h", "1h 30m", "45m". A cloud's is shown with a "~" —
    /// clouds are elastic — and an event's without.
    static func duration(minutes: Int) -> String {
        let (hours, rest) = (minutes / 60, minutes % 60)
        switch (hours, rest) {
        case (0, _): return "\(rest)m"
        case (_, 0): return "\(hours)h"
        default: return "\(hours)h \(rest)m"
        }
    }
}

/// Diagonal lines, ////, filling whatever space they're given.
private struct Hatching: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 6
            var path = Path()
            var x = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += spacing
            }
            context.stroke(path, with: .color(color), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}

/// Where you are in the day: a rule in the project's colour, broken near
/// its left end by the time — the right-hand column is already all times.
private struct NowLine: View {
    let time: ClockTime
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(color).frame(width: 12, height: 1.5)
            Text(time.description)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
            Rectangle().fill(color).frame(height: 1.5)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Now, \(time.description)")
    }
}

/// "Show later · 3" while collapsed; filled in, "Hide later", once open.
private struct LaterButton: View {
    let count: Int
    let isExpanded: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(isExpanded ? "Hide later" : "Show later · \(count)")
                Spacer()
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
            }
            .fontWeight(.semibold)
            .foregroundStyle(isExpanded ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(isExpanded ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
            .overlay(Rectangle().strokeBorder(.primary, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
