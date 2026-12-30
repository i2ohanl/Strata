//
//  NotificationScheduler.swift
//  Strata
//

import Foundation
import os
import UserNotifications

/// An actor so two replacements never interleave and drop each other's reminders.
actor NotificationScheduler {
    private let queue: any PendingNotificationQueue
    private let log = Logger(subsystem: "com.rohan.Strata", category: "notifications")

    init(queue: any PendingNotificationQueue = SystemNotificationQueue()) {
        self.queue = queue
    }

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

private nonisolated struct SystemNotificationQueue: PendingNotificationQueue {
    func requestAuthorization() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func removeAllPending() async {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func add(_ reminder: PlannedReminder) async throws {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default

        // In GMT so it names one instant; local components would shift if the device changes zone before it fires.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        var components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: reminder.fireDate)
        components.calendar = calendar
        components.timeZone = .gmt

        let request = UNNotificationRequest(
            identifier: reminder.id.uuidString,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        try await UNUserNotificationCenter.current().add(request)
    }
}
