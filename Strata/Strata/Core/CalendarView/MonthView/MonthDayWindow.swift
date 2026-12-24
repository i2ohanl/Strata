//
//  MonthDayWindow.swift
//  Strata
//

import Foundation

/// The part of each day a month box covers, left to right: 08:00 to 22:00.
nonisolated enum MonthDayWindow {
    static let minutes = 8 * ClockTime.minutesPerHour..<22 * ClockTime.minutesPerHour
}
