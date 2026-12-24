//
//  BuiltInReminderPolicy.swift
//  Strata
//

import Foundation

/// Stands in for user settings until they exist.
nonisolated struct BuiltInReminderPolicy: ReminderPolicy {
    private static let remindedTypes: Set<BlockType> = [.event, .task]

    func rule(for block: Block) -> ReminderRule {
        ReminderRule(
            isEnabled: Self.remindedTypes.contains(block.type),
            untimedFireTime: ClockTime(hour: 8, minute: 0)!,
            minutesBeforeStart: 30)
    }
}
