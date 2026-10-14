//
//  ReminderRule.swift
//  Strata
//

import Foundation

/// How one block is reminded about: whether at all, and when.
///
/// Three independent fields, not one "when" value, because a rule answers
/// both halves of the question at once — a placed block is reminded
/// `leadMinutes` before it starts, an untimed one at `untimedAt` on its day —
/// and a block's own setting may change one field and leave the rest to the
/// broader rule.
nonisolated struct ReminderRule: Hashable, Sendable {
    /// Whether a notification is scheduled for the block at all.
    var isEnabled: Bool

    /// For an untimed block: the time on its day the reminder fires.
    var untimedAt: ClockTime

    /// For a placed block: how many minutes before its start (a task's time,
    /// an event's start) the reminder fires.
    var leadMinutes: Int
}
