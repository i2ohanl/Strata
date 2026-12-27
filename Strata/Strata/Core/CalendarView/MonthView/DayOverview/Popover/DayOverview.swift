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
