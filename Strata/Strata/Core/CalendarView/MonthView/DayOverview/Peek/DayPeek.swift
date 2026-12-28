//
//  DayPeek.swift
//  Strata
//

import Foundation

/// Which day's overview is showing while Option is held. The first day waits for a delay; later ones follow the pointer at once.
nonisolated struct DayPeek: Equatable {
    static let delay = Duration.milliseconds(400)

    private(set) var shownDay: CalendarDate?
    private var hoveredDay: CalendarDate?
    private var isOptionHeld = false

    /// The day to open once the pointer has rested on it for `delay`.
    var pendingDay: CalendarDate? {
        isOptionHeld && shownDay == nil ? hoveredDay : nil
    }

    /// `nil` is off the month, which keeps an open overview where it is.
    mutating func hover(_ day: CalendarDate?) {
        hoveredDay = day
        if shownDay != nil, let day { shownDay = day }
    }

    mutating func setOptionHeld(_ isHeld: Bool) {
        isOptionHeld = isHeld
        if !isHeld { shownDay = nil }
    }

    mutating func openPendingDay() {
        if let pendingDay { shownDay = pendingDay }
    }
}
