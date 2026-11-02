//
//  ReminderInputs.swift
//  Strata
//

import Foundation

/// Equatable so a database change that leaves these the same can be skipped.
nonisolated struct ReminderInputs: Equatable, Sendable {
    var blocks: [Block]
    var homeZone: TimeZone
}
