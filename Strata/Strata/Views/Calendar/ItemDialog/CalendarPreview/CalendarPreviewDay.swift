//
//  CalendarPreviewDay.swift
//  Strata
//

import SwiftUI

/// One day of the popup's calendar preview: its header, the strip of untimed
/// things, then the day's twenty-four hours with each placed thing at its
/// own minute. Things use the upcoming rail's rows, at its scale — half an
/// hour is one task row — so a gap on the clock is a gap on the screen.
struct CalendarPreviewDay: View {
    let layout: CalendarPreviewLayout
    /// The project's stored colour, for anything without its own (§4).
    let projectColor: String?
    /// The thing being created, drawn with a white border.
    let draftID: UUID?
    /// The time now, when this day is today; `nil` on any other day.
    let now: ClockTime?

    /// How tall a minute is: half an hour is a task row.
    static let minuteHeight = UpcomingRow.baseHeight / CGFloat(CalendarPreviewLayout.minimumMinutes)
    static let hourHeight = minuteHeight * 60
    /// The width left of the clock for the hours.
    private static let gutter: CGFloat = 40
    private static let gap: CGFloat = 3
    private static let labelOverhang: CGFloat = 8

    /// Where in the scroll view an hour of `day` is, for scrolling to it.
    static func hourID(_ day: CalendarDate, _ hour: Int) -> String {
        "\(day)-\(hour)"
    }

    /// The row the pointer is over, which has its hover card up.
    @State private var hoveredID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: UpcomingRail.format(layout.day, "EEE").uppercased(),
                        detail: UpcomingRail.format(layout.day, "MMMd"))

            ForEach(layout.untimed) { entry in
                hoverable(row(entry, height: nil), entry)
                    .overlay {
                        if entry.id == draftID { draftOutline(for: entry.block) }
                    }
            }

            clock
                // Room for the first hour's label, which is centred on its
                // rule and so reaches above the clock.
                .padding(.top, Self.labelOverhang)
        }
    }

    private var clock: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { hour in
                    hourRow(hour)
                        .id(Self.hourID(layout.day, hour))
                }
            }

            GeometryReader { proxy in
                let width = proxy.size.width - Self.gutter
                ForEach(layout.placed) { placed in
                    let columns = CGFloat(placed.columnCount)
                    let columnWidth = (width - Self.gap * (columns - 1)) / columns
                    hoverable(row(placed.entry, height: CGFloat(placed.minutes.count) * Self.minuteHeight),
                              placed.entry)
                        .frame(width: columnWidth)
                        .overlay {
                            if placed.id == draftID { draftOutline(for: placed.entry.block) }
                        }
                        .offset(x: Self.gutter + CGFloat(placed.column) * (columnWidth + Self.gap),
                                y: CGFloat(placed.minutes.lowerBound) * Self.minuteHeight)
                        .zIndex(placed.id == draftID ? 1 : 0)
                }
            }

            if let now {
                nowLine(now)
            }
        }
        .frame(height: Self.hourHeight * 24)
    }

    /// `row` with a card beside it, while the pointer is over it, that gives
    /// the whole name and the times — the rows are too narrow to.
    private func hoverable(_ row: some View, _ entry: PerDayTimelineEntry) -> some View {
        row
            .onHover { isInside in
                if isInside {
                    hoveredID = entry.id
                } else if hoveredID == entry.id {
                    hoveredID = nil
                }
            }
            .popover(isPresented: Binding(get: { hoveredID == entry.id },
                                          set: { if !$0, hoveredID == entry.id { hoveredID = nil } }),
                     arrowEdge: .top) {
                CalendarPreviewHoverCard(entry: entry)
            }
    }

    /// The white border around the thing being created, in the shape of
    /// its row: rounded ends for a cloud.
    @ViewBuilder
    private func draftOutline(for block: Block) -> some View {
        if case .cloud = block.payload {
            RoundedRectangle(cornerRadius: UpcomingRow.baseHeight / 2)
                .strokeBorder(.draftBorder, lineWidth: 2)
        } else {
            Rectangle().strokeBorder(.draftBorder, lineWidth: 2)
        }
    }

    /// Where you are in the day: a rule in the project's colour across the
    /// clock, with a dot at its left end, over anything it crosses.
    private func nowLine(_ now: ClockTime) -> some View {
        let color = Color(stored: projectColor)
        return HStack(spacing: 0) {
            Circle().fill(color).frame(width: 7, height: 7)
            Rectangle().fill(color).frame(height: 1.5)
        }
        .padding(.leading, Self.gutter - 6)
        .offset(y: CGFloat(now.minutesSinceMidnight) * Self.minuteHeight - 3.5)
        .zIndex(2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Now, \(now.description)")
    }

    /// A rule across the clock at exactly the hour, with its label centred
    /// on the rule at the left.
    private func hourRow(_ hour: Int) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(ClockTime(hour: hour, minute: 0)!.description)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.tertiary)
                .frame(width: Self.gutter - 6, alignment: .leading)
                .fixedSize()
                .frame(height: 0)
                .offset(y: -0.5)
            Rectangle()
                .fill(.quaternary)
                .frame(height: 1)
        }
        .frame(height: Self.hourHeight, alignment: .top)
    }

    private func row(_ entry: PerDayTimelineEntry, height: CGFloat?) -> some View {
        UpcomingRow(entry: entry, color: color(of: entry.block), dayStyle: .none,
                    scaledHeight: height, onToggle: {})
    }

    private func color(of block: Block) -> Color {
        Color(stored: block.ownColor ?? projectColor)
    }
}
