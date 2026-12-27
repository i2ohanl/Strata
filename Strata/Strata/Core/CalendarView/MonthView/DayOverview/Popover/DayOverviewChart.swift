//
//  DayOverviewChart.swift
//  Strata
//

import SwiftUI

struct DayOverviewChart: View {
    let chart: DayOverviewLayout.Chart
    let color: (Block) -> Color
    let now: ClockTime?

    private static let hourHeight: CGFloat = 20
    private static let minuteHeight = hourHeight / CGFloat(ClockTime.minutesPerHour)
    private static let labelledHours = Array(stride(from: 0, through: ClockTime.hoursPerDay, by: 3))
    private static let gutter: CGFloat = 42
    private static let gap: CGFloat = 3
    private static let taskLineHeight: CGFloat = 3
    /// Half a label, which is centred on its rule and reaches past the first one.
    private static let labelOverhang: CGFloat = 7

    static let height = hourHeight * CGFloat(ClockTime.hoursPerDay) + 2 * labelOverhang

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width - Self.gutter
            ZStack(alignment: .topLeading) {
                ForEach(Self.labelledHours, id: \.self, content: hourRule)
                ForEach(chart.clouds) { placed in
                    RoundedRectangle.standardBox
                        .fill(color(placed.entry.block).opacity(.subtle))
                        .modifier(ColumnPlacement(placed: placed, width: width))
                }
                ForEach(chart.events) { placed in
                    eventBlock(color(placed.entry.block))
                        .modifier(ColumnPlacement(placed: placed, width: width))
                }
                ForEach(chart.tasks) { taskLine($0, width: width) }
                if let now { nowLine(now) }
            }
        }
        .padding(.vertical, Self.labelOverhang)
        .frame(height: Self.height)
        // The list beside it already says everything the chart draws.
        .accessibilityHidden(true)
    }

    private struct ColumnPlacement: ViewModifier {
        let placed: CalendarPreviewLayout.Placed
        let width: CGFloat

        func body(content: Content) -> some View {
            let columns = CGFloat(placed.columnCount)
            let columnWidth = (width - DayOverviewChart.gap * (columns - 1)) / columns
            content
                .frame(width: max(columnWidth, 1),
                       height: CGFloat(placed.drawnMinutes.count) * DayOverviewChart.minuteHeight)
                .offset(x: DayOverviewChart.gutter + CGFloat(placed.column) * (columnWidth + DayOverviewChart.gap),
                        y: CGFloat(placed.drawnMinutes.lowerBound) * DayOverviewChart.minuteHeight)
        }
    }

    private func hourRule(_ hour: Int) -> some View {
        HStack(spacing: 0) {
            Text(ClockTime(hour: hour % ClockTime.hoursPerDay, minute: 0)!.description)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.tertiary)
                .frame(width: Self.gutter, alignment: .leading)
            rule
        }
        .frame(height: 0)
        .offset(y: Self.hourHeight * CGFloat(hour))
    }

    private var rule: some View {
        Rectangle().fill(.gridLine).frame(height: 1)
    }

    private func eventBlock(_ color: Color) -> some View {
        Rectangle()
            .fill(color.opacity(.medium))
            .overlay(alignment: .leading) { Rectangle().fill(color).frame(width: 3) }
    }

    @ViewBuilder
    private func taskLine(_ entry: BlockOnDay, width: CGFloat) -> some View {
        if let time = entry.shownStartTime {
            Capsule()
                .fill(color(entry.block).opacity(entry.isDoneTask ? .firm : nil))
                .frame(width: max(width, 1), height: Self.taskLineHeight)
                .offset(x: Self.gutter, y: y(of: time) - Self.taskLineHeight / 2)
        }
    }

    private func nowLine(_ now: ClockTime) -> some View {
        HStack(spacing: 0) {
            Circle().fill(.nowLine).frame(width: 7, height: 7)
            Rectangle().fill(.nowLine).frame(height: 1.5)
        }
        .padding(.leading, Self.gutter - 7)
        .frame(height: 0)
        .offset(y: y(of: now))
    }

    private func y(of time: ClockTime) -> CGFloat {
        CGFloat(time.minutesSinceMidnight) * Self.minuteHeight
    }
}
