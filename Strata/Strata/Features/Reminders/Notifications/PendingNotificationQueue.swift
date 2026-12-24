//
//  PendingNotificationQueue.swift
//  Strata
//

import Foundation

/// A protocol so tests can stand in for macOS's queue of pending notifications.
nonisolated protocol PendingNotificationQueue: Sendable {
    func requestAuthorization() async throws -> Bool

    func removeAllPending() async

    func add(_ reminder: PlannedReminder) async throws
}
