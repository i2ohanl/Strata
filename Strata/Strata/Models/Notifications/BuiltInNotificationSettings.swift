//
//  BuiltInNotificationSettings.swift
//  Strata
//

import Foundation

/// The 0.x policy, fixed in code: events and tasks are reminded 30 minutes
/// before they start, or at 08:00 on their day when they have no time; clouds
/// and every other type are never reminded about.
nonisolated struct BuiltInNotificationSettings: NotificationSettings {
    private static let standard = ReminderRule(
        isEnabled: true, untimedAt: ClockTime(hour: 8, minute: 0)!, leadMinutes: 30)

    func rule(for block: Block) -> ReminderRule {
        var rule = Self.standard
        switch block.type {
        case .event, .task:
            break
        case .cloud, .note, .todo, .text, .header2, .project:
            rule.isEnabled = false
        }
        return rule
    }
}
