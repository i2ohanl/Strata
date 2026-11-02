//
//  OverlapGroupRow.swift
//  Strata
//

import SwiftUI

/// An overlap group of events and clouds, side by side on one clock that runs down
/// the row at a task row per half hour: each block starts at the height
/// of its start time, so "now" is one height across all of them. Blocks
/// are hatched down to it — all of one that's over — and while the group is
/// under way, the "now" line carries on either side of it — ──|group|── —
/// out in the rail's margins so it never crosses a block.
///
/// Each block takes the first column it fits in below what's already
/// there — so one that has ended sits above one still to come — and the
/// columns share the width evenly. None is shorter than a task row, even
/// if that runs it past its end.
struct OverlapGroupRow: View {
    let group: RailDayRows.OverlapGroup
    /// Only under Today.
    let now: ClockTime?
    let lineColor: Color
    let color: (Block) -> Color
    var onSelect: (Block) -> Void

    private struct Placed: Identifiable {
        let entry: PerDayTimelineEntry
        let minutes: Range<Int>
        let y: CGFloat
        let height: CGFloat

        var id: UUID { entry.id }
    }

    /// The gap between blocks stacked in one column, as between rows.
    private static let gap: CGFloat = 4
    /// Fits inside the rail's 16pt side margins.
    private static let stubLength: CGFloat = 12

    var body: some View {
        let columns = columns()
        let height = columns.joined().map { $0.y + $0.height }.max() ?? 0
        let nowMinute = now?.minutesSinceMidnight

        HStack(alignment: .top, spacing: Self.gap) {
            ForEach(columns.indices, id: \.self) { column in
                ZStack(alignment: .topLeading) {
                    ForEach(columns[column]) { placed in
                        UpcomingRow(entry: placed.entry, color: color(placed.entry.block), dayStyle: .none,
                                    scaledHeight: placed.height,
                                    hatchHeight: nowMinute.flatMap { hatchHeight(placed, now: $0) },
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

    /// The stretches of the "now" line, in x from the left end of the
    /// canvas — a stub's length wider than the row on each side: the whole
    /// width, less each column with a block across "now". Where every
    /// column has one, that's just the two stubs.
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

    /// How far down the row `minute` of the day is.
    private func y(minute: Int) -> CGFloat {
        UpcomingRow.baseHeight * Double(minute - group.minuteRange.lowerBound) / 30
    }

    /// Down to "now" while it's running, all of it once it's over.
    private func hatchHeight(_ placed: Placed, now: Int) -> CGFloat? {
        if now < placed.minutes.lowerBound { return nil }
        if now >= placed.minutes.upperBound { return placed.height }
        return y(minute: now) - placed.y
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
