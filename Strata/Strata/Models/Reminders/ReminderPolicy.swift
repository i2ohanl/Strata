//
//  ReminderPolicy.swift
//  Strata
//

import Foundation

nonisolated protocol ReminderPolicy: Sendable {
    func rule(for block: Block) -> ReminderRule
}
