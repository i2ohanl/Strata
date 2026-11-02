//
//  NotificationScheduler.swift
//  Strata
//

import Foundation
import os

/// An actor so two replacements never interleave and drop each other's reminders.
actor NotificationScheduler {
    private let queue: any PendingNotificationQueue
    private let log = Logger(subsystem: "com.rohan.Strata", category: "notifications")

    init(queue: any PendingNotificationQueue = SystemNotificationQueue()) {
        self.queue = queue
    }

    // App's one-time notification permission
    func requestAuthorization() async -> Bool {
        do {
            return try await queue.requestAuthorization()
        } catch {
            log.error("Notification permission request failed: \(error)")
            return false
        }
    }

    func replacePending(with plan: [PlannedReminder]) async {
        await queue.removeAllPending()

        for reminder in plan {
            do {
                try await queue.add(reminder)
            } catch {
                log.error("Could not schedule \(reminder.id): \(error)")
            }
        }
    }
}
