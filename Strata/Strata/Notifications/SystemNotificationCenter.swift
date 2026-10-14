//
//  SystemNotificationCenter.swift
//  Strata
//

import Foundation
import UserNotifications

/// The real notification centre. Once queued, the system fires a
/// notification itself — Strata doesn't need to be running.
nonisolated struct SystemNotificationCenter: NotificationCenterScheduling {
    func requestAuthorization() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func removeAllPending() async {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func add(_ notification: PlannedNotification) async throws {
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.sound = .default

        // Spelled out in GMT so it names one instant. Components in the
        // device's zone would be read again in whatever zone the device is in
        // when the time comes, and shift if it has moved since.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        var components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: notification.fireDate)
        components.calendar = calendar
        components.timeZone = .gmt

        let request = UNNotificationRequest(
            identifier: notification.id.uuidString,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        try await UNUserNotificationCenter.current().add(request)
    }
}
