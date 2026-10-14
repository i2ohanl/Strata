//
//  NotificationInputs.swift
//  Strata
//

import Foundation

/// Everything the planner reads from the database: the blocks that could
/// still need a reminder, and the zone untimed reminders are read in. Equatable
/// so a change that leaves it the same — typing in a note — can be spotted
/// and ignored.
nonisolated struct NotificationInputs: Equatable, Sendable {
    var blocks: [Block]
    var homeZone: TimeZone
}
