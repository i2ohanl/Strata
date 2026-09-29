//
//  UpcomingRail.swift
//  Strata
//

import AppKit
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
        let upcoming = Upcoming(blocks: blocks, today: today)

        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("UPCOMING")
                        .font(.caption.weight(.bold))
                        .tracking(1)
                        .foregroundStyle(.secondary)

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
    private func group(_ title: String, detail: String, items: [Upcoming.Item],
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
        case row(Upcoming.Row)

        var id: String {
            switch self {
            case .now: "now"
            case let .row(row): row.id.uuidString
            }
        }
    }

    /// A group's rows, and the "now" line among them — unless a run is
    /// under way, which marks "now" itself.
    private func entries(_ items: [Upcoming.Item], clockDay: CalendarDate?, now: ClockTime?) -> [Entry] {
        let rows = clockDay.map { Upcoming.rows(items, on: $0) } ?? items.map { .single($0) }
        var entries = rows.map(Entry.row)
        if let now, !rows.contains(where: { row in
            guard case let .run(run) = row else { return false }
            return run.minutes.contains(now.minutesSinceMidnight)
        }) {
            entries.insert(.now(now), at: Upcoming.nowIndex(in: rows, at: now))
        }
        return entries
    }

    /// Everything after this week, split by month.
    private func later(_ items: [Upcoming.Item], today: CalendarDate) -> some View {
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

    private func rows(_ items: [Upcoming.Item], dayStyle: UpcomingRow.DayStyle) -> some View {
        ForEach(items) { item in
            row(item, dayStyle: dayStyle)
        }
    }

    private func row(_ item: Upcoming.Item, dayStyle: UpcomingRow.DayStyle,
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
/// Tomorrow they're as tall as they are long, and the room that makes
/// holds the length, then the location, then the description, for as many
/// lines as fit — the rest is left off. Further out every one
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

    let item: Upcoming.Item
    let color: Color
    let dayStyle: DayStyle
    /// Its height under Today and Tomorrow; `nil` further out, where it's
    /// two lines.
    var scaledHeight: CGFloat?
    /// How far down it's hatched as gone by.
    var hatchHeight: CGFloat?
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

        case let .cloud(time, content):
            block(title: content.title, weight: .regular, time: cloudTime(time),
                  duration: item.durationMinutes.map { "~" + Self.duration(minutes: $0) },
                  location: content.location, description: content.description)
                .padding(.horizontal, 12)
                .frame(height: height, alignment: .top)
                .background(alignment: .top) { hatch }
                .background(color.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: Self.baseHeight / 2))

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
        var room = scaledHeight.map { height in
            Int(((height - Self.topPadding - Self.titleLine - Self.bottomPadding)
                 / Self.detailLine).rounded(.down))
        } ?? 1
        var lines: [DetailLine] = []
        if let duration, room > 0 {
            lines.append(DetailLine(text: duration))
            room -= 1
        }
        guard scaledHeight != nil else { return lines }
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
        scaledHeight ?? (Self.topPadding + Self.titleLine + Self.detailLine + Self.bottomPadding).rounded(.up)
    }

    /// Half an hour to a task row — the least anything gets.
    static func height(minutes: Int) -> CGFloat {
        (baseHeight * Double(max(minutes, 30)) / 30).rounded()
    }

    /// The part that has gone by, hatched over the tint and under the
    /// words.
    @ViewBuilder
    private var hatch: some View {
        if let hatchHeight, hatchHeight > 0 {
            Hatching(color: color.opacity(0.5))
                .frame(height: hatchHeight)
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

/// A run of events and clouds, side by side on one clock that runs down
/// the row at a task row per half hour: each block starts at the height
/// of its start time, so "now" is one height across all of them. Blocks
/// are hatched down to it — all of one that's over — and while the run is
/// under way, the "now" line carries on either side of it — ──|run|── —
/// out in the rail's margins so it never crosses a block.
///
/// Each block takes the first column it fits in below what's already
/// there — so one that has ended sits above one still to come — and the
/// columns share the width evenly. None is shorter than a task row, even
/// if that runs it past its end.
private struct RunRow: View {
    let run: Upcoming.Run
    /// Only under Today.
    let now: ClockTime?
    let lineColor: Color
    let color: (Block) -> Color

    private struct Placed: Identifiable {
        let item: Upcoming.Item
        let minutes: Range<Int>
        let y: CGFloat
        let height: CGFloat

        var id: UUID { item.id }
    }

    /// The gap between blocks stacked in one column, as between rows.
    private static let gap: CGFloat = 4
    /// Fits inside the rail's 16pt side margins.
    private static let stubLength: CGFloat = 12

    var body: some View {
        let columns = columns()
        let height = columns.joined().map { $0.y + $0.height }.max() ?? 0
        let nowMinute = now?.minutesSinceMidnight

        HStack(alignment: .top, spacing: Self.gap) {
            ForEach(columns.indices, id: \.self) { column in
                ZStack(alignment: .topLeading) {
                    ForEach(columns[column]) { placed in
                        UpcomingRow(item: placed.item, color: color(placed.item.block), dayStyle: .none,
                                    scaledHeight: placed.height,
                                    hatchHeight: nowMinute.flatMap { hatchHeight(placed, now: $0) },
                                    onToggle: {})
                            .padding(.top, placed.y)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .frame(height: height, alignment: .top)
        .overlay(alignment: .top) {
            if let nowMinute, run.minutes.contains(nowMinute) {
                let nowY = y(minute: nowMinute)
                let covered = columns.map { column in
                    column.contains { $0.y <= nowY && nowY < $0.y + $0.height }
                }
                Canvas { context, size in
                    for segment in Self.lineSegments(covered: covered, width: size.width) {
                        context.fill(Path(CGRect(x: segment.lowerBound, y: 0,
                                                 width: segment.upperBound - segment.lowerBound,
                                                 height: 1.5)),
                                     with: .color(lineColor))
                    }
                }
                .frame(height: 1.5)
                .padding(.horizontal, -Self.stubLength)
                .offset(y: nowY - 0.75)
                .accessibilityHidden(true)
            }
        }
    }

    /// The stretches of the "now" line, in x from the left end of the
    /// canvas — a stub's length wider than the row on each side: the whole
    /// width, less each column with a block across "now". Where every
    /// column has one, that's just the two stubs.
    private static func lineSegments(covered: [Bool], width: CGFloat) -> [Range<CGFloat>] {
        let columnWidth = (width - 2 * stubLength - gap * CGFloat(covered.count - 1)) / CGFloat(covered.count)
        var segments: [Range<CGFloat>] = []
        var start: CGFloat = 0
        for (column, isCovered) in covered.enumerated() where isCovered {
            let left = stubLength + CGFloat(column) * (columnWidth + gap)
            // The gap between two covered columns isn't a stretch of line.
            if left > start, !(column > 0 && covered[column - 1]) { segments.append(start..<left) }
            start = left + columnWidth
        }
        if width > start { segments.append(start..<width) }
        return segments
    }

    /// How far down the row `minute` of the day is.
    private func y(minute: Int) -> CGFloat {
        UpcomingRow.baseHeight * Double(minute - run.minutes.lowerBound) / 30
    }

    /// Down to "now" while it's running, all of it once it's over.
    private func hatchHeight(_ placed: Placed, now: Int) -> CGFloat? {
        if now < placed.minutes.lowerBound { return nil }
        if now >= placed.minutes.upperBound { return placed.height }
        return y(minute: now) - placed.y
    }

    private func columns() -> [[Placed]] {
        let day = run.items[0].day
        // Every item in a run has a span on its day.
        let placed = run.items
            .map { item in
                let minutes = item.minutes(on: day)!
                return Placed(item: item, minutes: minutes, y: y(minute: minutes.lowerBound).rounded(),
                              height: UpcomingRow.height(minutes: minutes.count))
            }
            .sorted { $0.y < $1.y }

        var columns: [[Placed]] = []
        for block in placed {
            if let index = columns.firstIndex(where: { $0.last!.y + $0.last!.height + Self.gap <= block.y }) {
                columns[index].append(block)
            } else {
                columns.append([block])
            }
        }
        return columns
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
