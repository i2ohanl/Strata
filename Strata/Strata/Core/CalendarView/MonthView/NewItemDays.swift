//
//  NewItemDays.swift
//  Strata
//

import Foundation

/// The days a new item is being created across in the month view: one from a double-click or Cmd-N, several from a drag.
nonisolated struct NewItemDays: Equatable {
    let first: CalendarDate
    let last: CalendarDate
    /// The day the popover points at: the one the drag was let go on.
    let anchor: CalendarDate
    /// False while the drag is under way; the popover opens once it is.
    let isSettled: Bool
    let hasBlankTimes: Bool

    init(on day: CalendarDate, hasBlankTimes: Bool = false) {
        self.init(first: day, last: day, anchor: day, isSettled: true, hasBlankTimes: hasBlankTimes)
    }

    /// A drag backwards is put in order; `to` stays the anchor.
    init(dragFrom from: CalendarDate, to: CalendarDate, isSettled: Bool) {
        self.init(first: min(from, to), last: max(from, to), anchor: to, isSettled: isSettled,
                  hasBlankTimes: false)
    }

    private init(first: CalendarDate, last: CalendarDate, anchor: CalendarDate, isSettled: Bool,
                 hasBlankTimes: Bool) {
        self.first = first
        self.last = last
        self.anchor = anchor
        self.isSettled = isSettled
        self.hasBlankTimes = hasBlankTimes
    }

    var isSingleDay: Bool { first == last }
}
