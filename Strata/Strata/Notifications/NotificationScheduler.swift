//
//  NotificationScheduler.swift
//  Strata
//

import Foundation
import os

/// Makes the system's pending notifications match a plan.
///
/// `reconcile` takes the whole plan each time and replaces what's waiting,
/// instead of working out what changed. The plan is at most about 60 items,
/// so starting over is cheap, and it can't leave a stale notification behind.
///
/// An actor so two reconciles never interleave: one's clear landing between
/// another's clear and adds would drop notifications.
actor NotificationScheduler {
    private let center: any NotificationCenterScheduling
    private let log = Logger(subsystem: "com.rohan.Strata", category: "notifications")

    init(center: any NotificationCenterScheduling = SystemNotificationCenter()) {
        self.center = center
    }

    /// Asks permission to show notifications. `false` when the user said no
    /// or the request failed. Scheduling without permission is harmless — the
    /// system just never shows them — so `reconcile` doesn't check this.
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization()
        } catch {
            log.error("Notification permission request failed: \(error)")
            return false
        }
    }

    /// Replaces everything pending with `plan`. One notification failing to
    /// queue is logged and doesn't stop the rest.
    func reconcile(_ plan: [PlannedNotification]) async {
        await center.removeAllPending()

        for notification in plan {
            do {
                try await center.add(notification)
            } catch {
                log.error("Could not schedule \(notification.id): \(error)")
            }
        }
    }
}
