//
//  CalendarFilterState.swift
//  Strata
//

import Foundation

/// How much of a sidebar row shows on the calendar. Only an area can be `some`.
nonisolated enum CalendarFilterState: Equatable, Sendable {
    case all, some, none

    init(shown: Int, of total: Int) {
        self = shown == 0 ? .none : shown == total ? .all : .some
    }

    /// Partly shown goes to fully shown, so a click never hides what is on screen unless everything is.
    var showsAfterClick: Bool { self != .all }
}
