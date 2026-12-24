//
//  OverlapGroupRow.swift
//  Strata
//

import SwiftUI

/// While the group is under way, the "now" line carries on either side of it, out in the rail's margins, so it never crosses a block.
struct OverlapGroupRow: View {
    let group: RailDayRows.OverlapGroup
    /// Only for today's groups, which draw "now".
    let passage: DayPassage?
    let lineColor: Color
    let color: (Block) -> Color
    var onSelect: (Block) -> Void

    private struct Placed: Identifiable {
        let entry: BlockOnDay
        let minutes: Range<Int>
        let y: CGFloat
        let height: CGFloat

        var id: UUID { entry.id }
    }

    private static let gap: CGFloat = 4
    /// Fits inside the rail's 16pt side margins.
    private static let stubLength: CGFloat = 12

    var body: some View {
        let columns = columns()
        let height = columns.joined().map { $0.y + $0.height }.max() ?? 0
        let nowMinute = passage?.now.minutesSinceMidnight

        HStack(alignment: .top, spacing: Self.gap) {
            ForEach(columns.indices, id: \.self) { column in
                ZStack(alignment: .topLeading) {
                    ForEach(columns[column]) { placed in
                        UpcomingRow(entry: placed.entry, color: color(placed.entry.block), dayStyle: .none,
                                    clockHeight: placed.height,
                                    elapsedHatchHeight: passage.flatMap { elapsedHatchHeight(placed, passage: $0) },
                                    onToggle: {}, onSelect: { onSelect(placed.entry.block) })
                            .padding(.top, placed.y)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .frame(height: height, alignment: .top)
        .overlay(alignment: .top) {
            if let nowMinute, group.minuteRange.contains(nowMinute) {
                let nowY = y(minute: nowMinute)
                let covered = columns.map { column in
                    column.contains { $0.y <= nowY && nowY < $0.y + $0.height }
                }
                Canvas { context, size in
                    for segment in Self.lineSegments(covered: covered, width: size.width) {
                        context.fill(Path(CGRect(x: segment.lowerBound, y: 0,
                                                 width: segment.upperBound - segment.lowerBound,
                                                 height: 1.5)),
                                     with: .color(lineColor))
                    }
                }
                .frame(height: 1.5)
                .padding(.horizontal, -Self.stubLength)
                .offset(y: nowY - 0.75)
                .accessibilityHidden(true)
            }
        }
    }

    /// The "now" line's stretches: the whole width less each column with a block across "now".
    private static func lineSegments(covered: [Bool], width: CGFloat) -> [Range<CGFloat>] {
        let columnWidth = (width - 2 * stubLength - gap * CGFloat(covered.count - 1)) / CGFloat(covered.count)
        var segments: [Range<CGFloat>] = []
        var start: CGFloat = 0
        for (column, isCovered) in covered.enumerated() where isCovered {
            let left = stubLength + CGFloat(column) * (columnWidth + gap)
            // The gap between two covered columns isn't a stretch of line.
            if left > start, !(column > 0 && covered[column - 1]) { segments.append(start..<left) }
            start = left + columnWidth
        }
        if width > start { segments.append(start..<width) }
        return segments
    }

    private func y(minute: Int) -> CGFloat {
        UpcomingRow.baseHeight * Double(minute - group.minuteRange.lowerBound) / Double(RailScale.minutesPerTaskRow)
    }

    private func elapsedHatchHeight(_ placed: Placed, passage: DayPassage) -> CGFloat? {
        let passed = passage.passedMinutes(of: placed.minutes, on: placed.entry.day)
        if passed == 0 { return nil }
        if passed == placed.minutes.count { return placed.height }
        return y(minute: placed.minutes.lowerBound + passed) - placed.y
    }

    private func columns() -> [[Placed]] {
        let day = group.entries[0].day
        // Every entry in an overlap group has a span on its day.
        let placed = group.entries
            .map { entry in
                let minutes = entry.minuteRange(clippedTo: day)!
                return Placed(entry: entry, minutes: minutes, y: y(minute: minutes.lowerBound).rounded(),
                              height: UpcomingRow.height(minutes: minutes.count))
            }
            .sorted { $0.y < $1.y }

        var columns: [[Placed]] = []
        for block in placed {
            if let index = columns.firstIndex(where: { $0.last!.y + $0.last!.height + Self.gap <= block.y }) {
                columns[index].append(block)
            } else {
                columns.append([block])
            }
        }
        return columns
    }
}
