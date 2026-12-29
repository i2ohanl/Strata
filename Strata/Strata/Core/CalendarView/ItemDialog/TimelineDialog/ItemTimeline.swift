//
//  ItemTimeline.swift
//  Strata
//

import SwiftUI

/// Every project's items around the new one. The band stays put, so the hours move behind it when the start changes.
struct ItemTimeline: View {
    let blocks: [Block]
    let day: CalendarDate
    /// `nil` for an item with no time, which sits above the morning.
    let startTime: ClockTime?
    let bandTop: CGFloat
    let height: CGFloat
    let color: (Block) -> Color

    static let gutter: CGFloat = 56
    /// An hour is as tall as the band.
    static let minuteHeight = DialogMetrics.bandHeight / CGFloat(ClockTime.minutesPerHour)
    private static let headerHeight: CGFloat = 44
    private static let trailingGap: CGFloat = 14
    private static let columnGap: CGFloat = 3
    private static let morning = ClockTime(hour: 8, minute: 0)!

    var body: some View {
        let layout = ItemTimelineLayout(blocks: blocks, window: window)
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                ForEach(layout.hours, id: \.self, content: hourRule)
                ForEach(layout.spans, content: span)
                ForEach(layout.tasks, content: taskLine)
            }
            .animation(.snappy, value: anchorMinute)
            .frame(width: DialogMetrics.sideColumnWidth, height: height, alignment: .topLeading)
            .mask(alignment: .top) {
                Rectangle().padding(.top, clockTop)
            }

            if startTime == nil { untimedRows }

            Text(day.formatted("EEEdMMM"))
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, Self.gutter)
                .frame(height: Self.headerHeight)
        }
        .frame(width: DialogMetrics.sideColumnWidth, height: height, alignment: .topLeading)
        .background(.sideColumn, in: Rectangle())
    }

    // MARK: - The scale

    private var anchorMinute: Int { day.minutesSinceEpoch(at: startTime ?? Self.morning) }

    private var anchorTop: CGFloat {
        startTime == nil ? bandTop + DialogMetrics.bandHeight + 34 : bandTop
    }

    private var clockTop: CGFloat {
        startTime == nil ? bandTop + DialogMetrics.bandHeight + 8 : Self.headerHeight
    }

    private var window: Range<Int> {
        let above = Int((anchorTop - clockTop) / Self.minuteHeight)
        let below = Int((height - anchorTop) / Self.minuteHeight)
        return (anchorMinute - above)..<(anchorMinute + below + 1)
    }

    private func y(_ minute: Int) -> CGFloat {
        anchorTop + CGFloat(minute - anchorMinute) * Self.minuteHeight
    }

    // MARK: - Pieces

    private func hourRule(_ minute: Int) -> some View {
        HStack(spacing: 10) {
            Text(CalendarDate.dateAndTime(atMinutesSinceEpoch: minute).1.description)
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: Self.gutter - 10, alignment: .trailing)
            Rectangle().fill(.timelineRule).frame(height: 1)
        }
        .frame(height: 0)
        .offset(y: y(minute))
    }

    private func span(_ piece: ItemTimelineLayout.Piece) -> some View {
        let color = color(piece.entry.block)
        return RoundedRectangle(cornerRadius: 6)
            .fill(color.opacity(.soft))
            .overlay(alignment: .bottomLeading) {
                if piece.showsTitle {
                    Text(piece.entry.block.calendarTitle)
                        .font(.system(size: 12))
                        .foregroundStyle(color)
                        .lineLimit(1)
                        .padding(8)
                }
            }
            .clipped()
            .padding(.vertical, 1)
            .modifier(ColumnPlacement(piece: piece, y: y(piece.minutes.lowerBound)))
    }

    private func taskLine(_ piece: ItemTimelineLayout.Piece) -> some View {
        let color = color(piece.entry.block)
        return VStack(alignment: .leading, spacing: 4) {
            Rectangle().fill(color).frame(height: 2)
            Text(piece.entry.block.calendarTitle)
                .font(.system(size: 12))
                .foregroundStyle(color)
                .lineLimit(1)
                .padding(.leading, 10)
        }
        .opacity(piece.entry.isDoneTask ? .medium : nil)
        .modifier(ColumnPlacement(piece: piece, y: y(piece.minutes.lowerBound)))
    }

    private struct ColumnPlacement: ViewModifier {
        let piece: ItemTimelineLayout.Piece
        let y: CGFloat

        func body(content: Content) -> some View {
            let width = DialogMetrics.sideColumnWidth - ItemTimeline.gutter - ItemTimeline.trailingGap
            let columns = CGFloat(piece.columnCount)
            let columnWidth = (width - ItemTimeline.columnGap * (columns - 1)) / columns
            content
                .frame(width: columnWidth, height: CGFloat(piece.minutes.count) * ItemTimeline.minuteHeight,
                       alignment: .top)
                .offset(x: ItemTimeline.gutter + CGFloat(piece.column) * (columnWidth + ItemTimeline.columnGap), y: y)
        }
    }

    // MARK: - No time

    /// The day's other untimed items, in the space above the band.
    private var untimedRows: some View {
        let blocks = ItemTimelineLayout.untimed(blocks, on: day)
        return Group {
            if let first = blocks.first {
                HStack(spacing: 6) {
                    Text(first.calendarTitle)
                        .foregroundStyle(color(first))
                        .lineLimit(1)
                    if blocks.count > 1 {
                        Text("+\(blocks.count - 1) more")
                            .foregroundStyle(.secondary)
                            .fixedSize()
                    }
                }
                .font(.system(size: 12))
                .padding(.leading, Self.gutter)
                .padding(.trailing, Self.trailingGap)
                .offset(y: 58)
            }
            Text("No time")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: Self.gutter - 6, height: DialogMetrics.bandHeight, alignment: .trailing)
                .offset(y: bandTop)
        }
    }
}
