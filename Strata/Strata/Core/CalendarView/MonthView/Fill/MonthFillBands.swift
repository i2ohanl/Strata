//
//  MonthFillBands.swift
//  Strata
//

import SwiftUI

/// A day's placed events and tasks with time running left to right across `window`; overlaps stack as rows.
/// Task lines are drawn over the events.
struct MonthFillBands: View {
    static let window = 8 * 60..<22 * 60

    let events: CalendarPreviewLayout
    let tasks: CalendarPreviewLayout
    let color: (Block) -> Color
    let hover: CalendarItemHover
    let onSelect: (Block) -> Void

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                ForEach(events.placed) { band($0, in: proxy.size) }
                ForEach(tasks.placed) { band($0, in: proxy.size) }
            }
        }
        .padding(.top, 2)
        .padding(.bottom, 3)
    }

    private func band(_ placed: CalendarPreviewLayout.Placed, in size: CGSize) -> some View {
        let rowHeight = size.height / CGFloat(placed.columnCount)
        let minuteWidth = size.width / CGFloat(Self.window.count)
        let width = max(CGFloat(placed.drawnMinutes.count) * minuteWidth, 1)
        let block = placed.entry.block
        return MonthFillBand(
            entry: placed.entry, color: color(block), hover: hover,
            isCutAtStart: placed.isCutAtStart, isCutAtEnd: placed.isCutAtEnd,
            onSelect: { onSelect(block) })
            .frame(width: width, height: rowHeight)
            .position(x: CGFloat(placed.drawnMinutes.lowerBound - Self.window.lowerBound) * minuteWidth + width / 2,
                      y: CGFloat(placed.column) * rowHeight + rowHeight / 2)
    }
}
