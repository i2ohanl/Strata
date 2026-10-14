//
//  PlannedNotification.swift
//  Strata
//

import Foundation

/// One notification that should be pending with the system: what to say and
/// the instant to say it.
nonisolated struct PlannedNotification: Hashable, Sendable, Identifiable {
    /// The block's id, so the notification can be found and replaced from it.
    let id: UUID
    let fireDate: Date
    let title: String
    let body: String
}
