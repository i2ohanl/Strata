//
//  MonthGrid.swift
//  Strata
//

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
