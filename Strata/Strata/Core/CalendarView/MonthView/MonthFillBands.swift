//
//  MonthFillBands.swift
//  Strata
//

import SwiftUI

/// A day's placed events and tasks with time running left to right across `MonthDayWindow`; overlaps stack as rows.
/// Task lines are drawn over the events.
struct MonthFillBands: View {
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
        let minuteWidth = size.width / CGFloat(MonthDayWindow.minutes.count)
        let width = max(CGFloat(placed.drawnMinutes.count) * minuteWidth, 1)
        let block = placed.entry.block
        return MonthFillBand(
            entry: placed.entry, color: color(block), hover: hover,
            isCutAtStart: placed.isCutAtStart, isCutAtEnd: placed.isCutAtEnd,
            onSelect: { onSelect(block) })
            .frame(width: width, height: rowHeight)
            .position(x: CGFloat(placed.drawnMinutes.lowerBound - MonthDayWindow.minutes.lowerBound) * minuteWidth + width / 2,
                      y: CGFloat(placed.column) * rowHeight + rowHeight / 2)
    }
}

private struct MonthFillBand: View {
    private static let cornerRadius: CGFloat = 2
    private static let borderWidth: CGFloat = 1

    let entry: BlockOnDay
    let color: Color
    let hover: CalendarItemHover
    let isCutAtStart: Bool
    let isCutAtEnd: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            shape
                .fill(color.opacity(entry.isTask ? nil : .soft))
                .overlay {
                    if isCutAtStart || isCutAtEnd { Hatching(color: color.opacity(.medium)).clipShape(shape) }
                }
                .overlay(shape.fill(hover.isHovered(entry.id) ? .hoverHighlight : .clear))
                .overlay {
                    // Pushed past a cut edge, so the clip leaves that side open.
                    shape.strokeBorder(color, lineWidth: Self.borderWidth)
                        .padding(.leading, isCutAtStart ? -Self.borderWidth : 0)
                        .padding(.trailing, isCutAtEnd ? -Self.borderWidth : 0)
                }
                .clipShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.block.calendarTitle)
        .opacity(isDone ? .firm : nil)
        .onHover { hover.setHovered($0, entry.id) }
        .pointerStyle(.link)
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: isCutAtStart ? 0 : Self.cornerRadius,
            bottomLeadingRadius: isCutAtStart ? 0 : Self.cornerRadius,
            bottomTrailingRadius: isCutAtEnd ? 0 : Self.cornerRadius,
            topTrailingRadius: isCutAtEnd ? 0 : Self.cornerRadius)
    }

    private var isDone: Bool {
        if case let .task(_, content) = entry.block.payload { content.done } else { false }
    }
}
