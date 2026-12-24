//
//  ReminderRule.swift
//  Strata
//

import Foundation

nonisolated struct ReminderRule: Hashable, Sendable {
    var isEnabled: Bool
    var untimedFireTime: ClockTime
    var minutesBeforeStart: Int
}
