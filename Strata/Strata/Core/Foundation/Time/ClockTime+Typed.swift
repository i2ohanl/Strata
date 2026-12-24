//
//  ClockTime+Typed.swift
//  Strata
//

import Foundation

nonisolated extension ClockTime {
    /// Only hh:mm and hhmm, so a half-typed time never reads as a different one.
    init?(typed text: String) {
        var typed = text.trimmingCharacters(in: .whitespaces)
        if typed.count == 4 {
            typed.insert(":", at: typed.index(typed.startIndex, offsetBy: 2))
        }
        self.init(typed)
    }
}
