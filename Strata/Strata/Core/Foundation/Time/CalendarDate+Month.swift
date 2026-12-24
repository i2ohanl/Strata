//
//  CalendarDate+Month.swift
//  Strata
//

import Foundation

nonisolated extension CalendarDate {
    private static let knownSunday = CalendarDate(year: 2000, month: 1, day: 2)!

    /// 0 is Sunday.
    var weekdayIndex: Int {
        ((days(since: Self.knownSunday) % 7) + 7) % 7
    }

    var firstOfMonth: CalendarDate {
        CalendarDate(year: year, month: month, day: 1)!
    }

    func addingMonths(_ months: Int) -> CalendarDate {
        let index = year * 12 + (month - 1) + months
        return CalendarDate(year: index / 12, month: index % 12 + 1, day: 1)!
    }
}
