//
//  DayOverview.swift
//  Strata
//

import SwiftUI

struct DayOverview: View {
    let layout: DayOverviewLayout
    let color: (Block) -> Color
    /// `nil` on any day but today.
    let now: ClockTime?

    private static let width: CGFloat = 460
    private static let emptyWidth: CGFloat = 220
    private static let chartWidth: CGFloat = 196

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(layout.day.formatted("EEEE")).font(.title3.weight(.semibold))
                Spacer()
                Text(layout.day.formatted("dMMMM")).foregroundStyle(.secondary)
            }
            if layout.list.isEmpty {
                Text("Nothing planned").foregroundStyle(.secondary)
            } else {
                HStack(alignment: .top, spacing: 16) {
                    DayOverviewList(list: layout.list, color: color)
                        .frame(height: DayOverviewChart.height)
                    DayOverviewChart(chart: layout.chart, color: color, now: now)
                        .frame(width: Self.chartWidth)
                }
            }
        }
        .padding(16)
        .frame(width: layout.list.isEmpty ? Self.emptyWidth : Self.width)
    }
}

private struct DayOverviewList: View {
    let list: DayOverviewLayout.List
    let color: (Block) -> Color

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section("Anytime", list.untimed)
                if !list.untimed.isEmpty && !list.timed.isEmpty { Divider() }
                section("Timed", list.timed)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private func section(_ title: String, _ entries: [BlockOnDay]) -> some View {
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                ForEach(entries) { DayOverviewRow(entry: $0, color: color($0.block)) }
            }
        }
    }
}

private struct DayOverviewRow: View {
    let entry: BlockOnDay
    let color: Color

    private static let markWidth: CGFloat = 11

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            mark.frame(width: Self.markWidth)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.block.calendarTitle)
                    .fontWeight(.medium)
                    .strikethrough(isDone)
                    .foregroundStyle(color.opacity(isDone ? .firm : nil))
                    .lineLimit(1)
                Text(entry.overviewTime)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityValue(entry.isTask ? (isDone ? "Done" : "Not done") : "")
    }

    @ViewBuilder
    private var mark: some View {
        switch entry.block.payload {
        case .task:
            Circle()
                .fill(isDone ? color.opacity(.firm) : .clear)
                .strokeBorder(color.opacity(isDone ? .firm : nil), lineWidth: 1.5)
                .frame(height: Self.markWidth)
                .padding(.top, 3)
        case .cloud:
            Capsule().fill(color.opacity(.soft))
        default:
            Rectangle().fill(color).frame(width: 3)
        }
    }

    private var isDone: Bool { entry.isDoneTask }
}

private struct DayOverviewChart: View {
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

#Preview {
    let day = CalendarDate("2026-12-28")!
    let zone = TimeZoneID("Australia/Melbourne")!
    func event(_ title: String, _ color: ColorPalette, _ start: String, _ end: String) -> Block {
        Block(ownerID: UUID(), payload: .event(
            .placed(startDate: day, startTime: ClockTime(start)!, endDate: day, endTime: ClockTime(end)!, timezone: zone),
            EventContent(title: title, color: color.hex)), updatedAt: Date())
    }
    let blocks = [
        event("Supervisor meeting", .rose, "10:00", "11:00"),
        event("Lab seminar", .sky, "14:00", "16:00"),
        event("Draft figures", .rose, "15:00", "16:30"),
        Block(ownerID: UUID(), payload: .task(
            .placed(date: day, time: ClockTime("17:00")!, timezone: zone),
            TaskContent(title: "Email ethics office", color: ColorPalette.lemon.hex)), updatedAt: Date()),
    ]
    return DayOverview(layout: DayOverviewLayout(blocks: blocks, on: day),
                       color: { $0.displayColor(projectColor: nil) }, now: ClockTime("13:20"))
        .preferredColorScheme(.dark)
}
