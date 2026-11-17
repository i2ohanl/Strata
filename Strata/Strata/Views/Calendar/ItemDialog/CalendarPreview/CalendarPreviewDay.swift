//
//  CalendarPreviewDay.swift
//  Strata
//

import SwiftUI

struct CalendarPreviewDay: View {
    let layout: CalendarPreviewLayout
    let project: ProjectContent?
    let draftID: UUID?
    let now: ClockTime?

    static let minuteHeight = UpcomingRow.baseHeight / CGFloat(CalendarPreviewLayout.minimumDrawnMinutes)
    static let hourHeight = minuteHeight * CGFloat(ClockTime.minutesPerHour)
    private static let gutter: CGFloat = 40
    private static let gap: CGFloat = 3
    private static let labelOverhang: CGFloat = 8

    static func hourID(_ day: CalendarDate, _ hour: Int) -> String {
        "\(day)-\(hour)"
    }

    @State private var hoveredID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GroupHeader(title: layout.day.formatted("EEE").uppercased(),
                        detail: layout.day.formatted("MMMd"))

            ForEach(layout.untimed) { entry in
                hoverable(row(entry, height: nil), entry)
                    .overlay {
                        if entry.id == draftID { draftOutline(for: entry.block) }
                    }
            }

            clock
                // Room for the first hour's label, which is centred on its rule and reaches above the clock.
                .padding(.top, Self.labelOverhang)
        }
    }

    private var clock: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<ClockTime.hoursPerDay, id: \.self) { hour in
                    hourRow(hour)
                        .id(Self.hourID(layout.day, hour))
                }
            }

            GeometryReader { proxy in
                let width = proxy.size.width - Self.gutter
                ForEach(layout.placed) { placed in
                    let columns = CGFloat(placed.columnCount)
                    let columnWidth = (width - Self.gap * (columns - 1)) / columns
                    hoverable(row(placed.entry, height: CGFloat(placed.drawnMinutes.count) * Self.minuteHeight),
                              placed.entry)
                        .frame(width: columnWidth)
                        .overlay {
                            if placed.id == draftID { draftOutline(for: placed.entry.block) }
                        }
                        .offset(x: Self.gutter + CGFloat(placed.column) * (columnWidth + Self.gap),
                                y: CGFloat(placed.drawnMinutes.lowerBound) * Self.minuteHeight)
                        .zIndex(placed.id == draftID ? 1 : 0)
                }
            }

            if let now {
                nowLine(now)
            }
        }
        .frame(height: Self.hourHeight * CGFloat(ClockTime.hoursPerDay))
    }

    /// The rows are too narrow for the whole name and times, so a card gives them on hover.
    private func hoverable(_ row: some View, _ entry: BlockOnDay) -> some View {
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
                CalendarItemHoverCard(entry: entry, project: project)
            }
    }

    @ViewBuilder
    private func draftOutline(for block: Block) -> some View {
        if case .cloud = block.payload {
            RoundedRectangle(cornerRadius: UpcomingRow.baseHeight / 2)
                .strokeBorder(.draftBorder, lineWidth: 2)
        } else {
            Rectangle().strokeBorder(.draftBorder, lineWidth: 2)
        }
    }

    private func nowLine(_ now: ClockTime) -> some View {
        let color = Color(stored: project?.color)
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

    private func row(_ entry: BlockOnDay, height: CGFloat?) -> some View {
        UpcomingRow(entry: entry, color: entry.block.displayColor(projectColor: project?.color), dayStyle: .none,
                    clockHeight: height, onToggle: {})
    }
}
