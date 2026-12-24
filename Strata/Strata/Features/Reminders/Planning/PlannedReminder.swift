//
//  PlannedReminder.swift
//  Strata
//

import Foundation

nonisolated struct PlannedReminder: Hashable, Sendable, Identifiable {
    /// The block's id, so a later plan replaces this reminder instead of adding a second.
    let id: UUID
    let fireDate: Date
    let title: String
    let body: String
}
