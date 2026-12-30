//
//  MonthGrid.swift
//  Strata
//

import CoreGraphics
import Foundation

/// Only the weeks that hold a day of the month, so 4 to 6 rows.
nonisolated struct MonthGrid: Equatable {
    static let daysPerWeek = 7

    let month: CalendarDate
    let days: [CalendarDate]

    init(containing date: CalendarDate) {
        month = date.firstOfMonth
        let firstShown = month.adding(days: -month.weekdayIndex)
        let daysInMonth = month.addingMonths(1).days(since: month)
        let weekCount = (month.weekdayIndex + daysInMonth + Self.daysPerWeek - 1) / Self.daysPerWeek
        days = (0..<weekCount * Self.daysPerWeek).map { firstShown.adding(days: $0) }
    }

    var weeks: [[CalendarDate]] {
        stride(from: 0, to: days.count, by: Self.daysPerWeek).map { Array(days[$0..<$0 + Self.daysPerWeek]) }
    }

    func isInMonth(_ day: CalendarDate) -> Bool {
        day.firstOfMonth == month
    }
}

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

/// The part of each day a month box covers, left to right: 08:00 to 22:00.
nonisolated enum MonthDayWindow {
    static let minutes = 8 * ClockTime.minutesPerHour..<22 * ClockTime.minutesPerHour
}
