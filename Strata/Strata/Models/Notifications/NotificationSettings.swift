//
//  NotificationSettings.swift
//  Strata
//

import Foundation

/// The one place notification policy lives: given a block, how is it
/// reminded about? `NotificationPlanner` asks this and nothing else, so the
/// policy can change — from fixed values to layered settings — without the
/// planner or the scheduler noticing.
nonisolated protocol NotificationSettings: Sendable {
    func rule(for block: Block) -> ReminderRule
}
