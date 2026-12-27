//
//  MonthWeeksGeometry.swift
//  Strata
//

import CoreGraphics

/// Where each day sits. Weeks share the height evenly and days the width, so a day follows from the point alone.
nonisolated struct MonthWeeksGeometry {
    let weeks: [[CalendarDate]]
    let size: CGSize

    /// A point outside the weeks snaps to their edge.
    func day(at point: CGPoint) -> CalendarDate {
        func index(_ offset: CGFloat, _ length: CGFloat, _ count: Int) -> Int {
            guard length > 0 else { return 0 }
            return min(max(Int(offset / (length / CGFloat(count))), 0), count - 1)
        }
        let row = index(point.y, size.height, weeks.count)
        return weeks[row][index(point.x, size.width, MonthGrid.daysPerWeek)]
    }

    /// `nil` when the day isn't in these weeks.
    func frame(of day: CalendarDate) -> CGRect? {
        guard let row = weeks.firstIndex(where: { $0.contains(day) }),
              let column = weeks[row].firstIndex(of: day) else { return nil }
        let width = size.width / CGFloat(MonthGrid.daysPerWeek)
        let height = size.height / CGFloat(weeks.count)
        return CGRect(x: CGFloat(column) * width, y: CGFloat(row) * height, width: width, height: height)
    }
}
