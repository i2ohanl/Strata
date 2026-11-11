//
//  MonthGrid.swift
//  Strata
//

import Foundation

nonisolated struct MonthGrid: Equatable {
    static let weekCount = 6
    static let daysPerWeek = 7

    let month: CalendarDate
    let days: [CalendarDate]

    init(containing date: CalendarDate) {
        month = date.firstOfMonth
        let firstShown = month.adding(days: -month.weekdayIndex)
        days = (0..<Self.weekCount * Self.daysPerWeek).map { firstShown.adding(days: $0) }
    }

    var weeks: [[CalendarDate]] {
        stride(from: 0, to: days.count, by: Self.daysPerWeek).map { Array(days[$0..<$0 + Self.daysPerWeek]) }
    }

    func isInMonth(_ day: CalendarDate) -> Bool {
        day.firstOfMonth == month
    }
}
