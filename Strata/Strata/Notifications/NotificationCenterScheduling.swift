//
//  NotificationCenterScheduling.swift
//  Strata
//

import Foundation

/// The few things `NotificationScheduler` needs from the system's
/// notification centre. A protocol so tests can stand in for it: the real one
/// can't be asked, from a test, what it has pending.
nonisolated protocol NotificationCenterScheduling: Sendable {
    /// Asks the user for permission to show notifications, if they haven't
    /// been asked. Returns whether notifications are allowed.
    func requestAuthorization() async throws -> Bool

    /// Drops every notification this app has waiting.
    func removeAllPending() async

    /// Queues one notification to fire at its `fireDate`, replacing any
    /// waiting one with the same id.
    func add(_ notification: PlannedNotification) async throws
}
