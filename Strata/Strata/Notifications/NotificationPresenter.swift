//
//  NotificationPresenter.swift
//  Strata
//

import Foundation
import UserNotifications

/// Lets a notification show as a banner while Strata is the frontmost app.
/// By default the system holds notifications back from the app in front, and
/// a reminder that fires while you're looking at the calendar would be lost.
///
/// The notification centre keeps its delegate weakly, so `install()` hands it
/// a shared instance that lives for the whole run.
nonisolated final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate, Sendable {
    private static let shared = NotificationPresenter()

    static func install() {
        UNUserNotificationCenter.current().delegate = shared
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
