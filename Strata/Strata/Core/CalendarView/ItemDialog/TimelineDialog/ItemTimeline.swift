//
//  ItemTimeline.swift
//  Strata
//

import SwiftUI

/// Every project's items around the new one. The band stays put, so the hours move behind it when the start changes.
struct ItemTimeline: View {
    let layout: ItemTimelineLayout
    let title: String
    /// The day's other untimed items, shown above the band; `nil` while the item has a time.
    let untimed: [Block]?
    /// The cloud the new one was refused for.
    let clashingID: UUID?
    let color: (Block) -> Color

    private static let gutter = ItemTimelineLayout.gutter
    private static let trailingGap: CGFloat = 14
    private static let columnGap: CGFloat = 3
    private static let dayBarWidth: CGFloat = 14
    private static let besideWidth: CGFloat = 84
    private static let dayTitleRise: CGFloat = 4

    var body: some View {
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                ForEach(layout.marks, id: \.self, content: mark)
                ForEach(layout.spans) { piece in
                    placed(piece, span(piece))
                }
                ForEach(layout.tasks) { piece in
                    placed(piece, taskLine(piece))
                }
                if layout.scale == .days {
                    ForEach((layout.spans + layout.tasks).filter(\.showsTitle), content: dayTitle)
                }
            }
            .animation(.snappy, value: layout)
            .frame(width: DialogMetrics.sideColumnWidth, alignment: .topLeading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .mask {
                // A day's names stand a little above their bars.
                Rectangle().padding(.top, layout.clockTop - (layout.scale == .days ? Self.dayTitleRise : 0))
            }

            if let untimed { untimedRows(untimed) }

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, Self.gutter)
                .frame(height: DialogMetrics.topRowHeight)
                .padding(.top, DialogMetrics.topRowTop)
        }
        .frame(width: DialogMetrics.sideColumnWidth, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(.sideColumn, in: Rectangle())
    }

    // MARK: - Hours and days

    @ViewBuilder
    private func mark(_ minute: Int) -> some View {
        let (date, time) = CalendarDate.dateAndTime(atMinutesSinceEpoch: minute)
        let isMidnight = time.minutesSinceMidnight == 0
        if layout.scale == .days {
            Rectangle().fill(.timelineRule)
                .frame(height: 1)
                .offset(y: layout.y(minute))
            Text(date.formatted("EEEd"))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize()
                .padding(.leading, 10)
                .offset(y: max(layout.y(minute), ItemTimelineLayout.headerHeight) + 5)
        } else {
            HStack(spacing: 10) {
                Text(isMidnight ? date.formatted("EEEd") : time.description)
                    .font(.system(size: 11, weight: isMidnight ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isMidnight ? .primary : .secondary)
                    .fixedSize()
                    .frame(width: Self.gutter - 10, alignment: .trailing)
                Rectangle().fill(.timelineRule).frame(height: 1)
            }
            .frame(height: 0)
            .offset(y: layout.y(minute))
        }
    }

    // MARK: - Pieces

    private func span(_ piece: ItemTimelineLayout.Piece) -> some View {
        let color = color(piece.entry.block)
        let isClashing = piece.entry.id == clashingID
        let isDay = layout.scale == .days
        return RoundedRectangle(cornerRadius: isDay ? 2 : 6)
            .fill(isDay ? color : color.opacity(.soft))
            .strokeBorder(.danger, lineWidth: isClashing ? 2 : 0)
            .overlay(alignment: .bottomLeading) {
                if piece.showsTitle && !isDay {
                    name(of: piece).padding(8)
                }
            }
            .clipped()
            .padding(.vertical, isDay ? 0 : 1)
            .frame(height: max(layout.height(of: piece), isDay ? 4 : 0))
    }

    private func taskLine(_ piece: ItemTimelineLayout.Piece) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Rectangle().fill(color(piece.entry.block)).frame(height: 2)
            if piece.showsTitle && layout.scale == .hours {
                name(of: piece).padding(.leading, 10)
            }
        }
        .opacity(piece.entry.isDoneTask ? .medium : nil)
    }

    private func dayTitle(_ piece: ItemTimelineLayout.Piece) -> some View {
        name(of: piece)
            .padding(.leading, Self.gutter + Self.dayBarWidth + 8)
            .padding(.trailing, Self.trailingGap)
            .offset(y: layout.y(piece.minutes.lowerBound) + (piece.entry.isTask ? 4 : -Self.dayTitleRise))
    }

    private func name(of piece: ItemTimelineLayout.Piece) -> some View {
        Text(piece.entry.block.calendarTitle)
            .font(.system(size: 12))
            .foregroundStyle(color(piece.entry.block))
            .lineLimit(1)
    }

    private func placed(_ piece: ItemTimelineLayout.Piece, _ content: some View) -> some View {
        let width: CGFloat = if layout.scale == .days && (piece.isBesideItem || !piece.entry.isTask) {
            Self.dayBarWidth
        } else if piece.isBesideItem {
            Self.besideWidth
        } else {
            DialogMetrics.sideColumnWidth - Self.gutter - Self.trailingGap
        }
        let columns = CGFloat(piece.columnCount)
        let gap = layout.scale == .days ? 1 : Self.columnGap
        let columnWidth = max((width - gap * (columns - 1)) / columns, 1)
        return content
            .frame(width: columnWidth, alignment: .top)
            .offset(x: Self.gutter + CGFloat(piece.column) * (columnWidth + gap), y: layout.y(piece.minutes.lowerBound))
    }

    // MARK: - No time

    private func untimedRows(_ blocks: [Block]) -> some View {
        Group {
            if let first = blocks.first {
                HStack(spacing: 7) {
                    if case .task = first.payload {
                        Circle()
                            .strokeBorder(color(first), lineWidth: 1.5)
                            .frame(width: 10, height: 10)
                    }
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
                .offset(y: 64)
            }
            Text("No time")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: Self.gutter - 6, height: DialogMetrics.bandHeight, alignment: .trailing)
                .offset(y: ItemTimelineLayout.bandTop)
        }
    }
}
