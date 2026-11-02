//
//  UpcomingRow.swift
//  Strata
//

import AppKit
import SwiftUI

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
struct UpcomingRow: View {
    /// How much of the day the time label repeats: nothing under Today or
    /// Tomorrow, the weekday under This week, weekday and date under Later.
    enum DayStyle {
        case none
        case weekday
        case weekdayAndDate
    }

    let entry: PerDayTimelineEntry
    let color: Color
    let dayStyle: DayStyle
    /// Its height under Today and Tomorrow; `nil` further out, where it's
    /// two lines.
    var scaledHeight: CGFloat?
    /// How far down it's hatched as gone by.
    var hatchHeight: CGFloat?
    var onToggle: () -> Void
    /// The row was clicked, anywhere but a task's box.
    var onSelect: () -> Void = {}

    @State private var isBoxHovered = false
    @State private var isHovered = false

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
        content
            // Lightens under the pointer, in the row's own shape, so it
            // reads as something to click.
            .overlay(hoverShape.fill(isHovered ? .hoverHighlight : .clear))
            .contentShape(Rectangle())
            .onHover { hovering in
                isHovered = hovering
                if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
            .onTapGesture(perform: onSelect)
            .accessibilityAddTraits(.isButton)
    }

    private var hoverShape: some Shape {
        switch entry.block.payload {
        case .cloud: RoundedRectangle(cornerRadius: Self.baseHeight / 2)
        case .task: RoundedRectangle(cornerRadius: 4)
        default: RoundedRectangle(cornerRadius: 0)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch entry.block.payload {
        // An untimed event is a faint tint with its title in the project's
        // colour, so it reads as free of the clock — not as something
        // that's been and gone.
        case let .event(time, content):
            block(title: content.title, weight: .semibold, time: eventTime(time),
                  duration: entry.durationMinutes.map(Self.duration(minutes:)),
                  location: content.location, description: content.description,
                  textColor: time.isPlaced ? nil : color)
                .padding(.leading, 11)
                .padding(.trailing, 8)
                .frame(height: height, alignment: .top)
                .background(alignment: .top) { hatch }
                .background(color.opacity(time.isPlaced ? .soft : .faint))
                .overlay(alignment: .leading) {
                    Rectangle().fill(color).frame(width: 3)
                }

        case let .cloud(time, content):
            block(title: content.title, weight: .regular, time: cloudTime(time),
                  duration: entry.durationMinutes.map { "~" + Self.duration(minutes: $0) },
                  location: content.location, description: content.description)
                .padding(.horizontal, 12)
                .frame(height: height, alignment: .top)
                .background(alignment: .top) { hatch }
                .background(color.opacity(.subtle))
                .clipShape(RoundedRectangle(cornerRadius: Self.baseHeight / 2))

        case let .task(_, content):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Button(action: onToggle) {
                    // Brightens under the pointer, as a todo's box does.
                    Image(systemName: content.done ? "checkmark.square.fill" : "square")
                        .foregroundStyle(color.opacity(isBoxHovered ? nil : .firm))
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
                label(join(day, entry.startTime?.description))
            }
            .padding(.horizontal, 8)
            .frame(height: Self.baseHeight)

        default:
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
            Hatching(color: color.opacity(.medium))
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
            if entry.isCarriedOverFromEarlierDay {
                return "since \(UpcomingRail.format(startDate, "EEEd"))"
            }
            return join(day, startTime.description)
        case .unplaced:
            return join(day, "Anytime")
        }
    }

    private func cloudTime(_ time: CloudTime) -> String {
        if entry.isCarriedOverFromEarlierDay {
            return "since \(UpcomingRail.format(time.startDate, "EEEd"))"
        }
        return join(day, time.startTime.description)
    }

    /// The day part of the label, as `dayStyle` asks.
    private var day: String? {
        switch dayStyle {
        case .none: nil
        case .weekday: UpcomingRail.format(entry.day, "EEE")
        case .weekdayAndDate: UpcomingRail.format(entry.day, "EEEd")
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
