//
//  ForegroundNotificationPresenter.swift
//  Strata
//

import Foundation
import UserNotifications

/// Without this, macOS hides notifications from the app that's in front.
nonisolated final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate, Sendable {
    // The notification centre holds its delegate weakly.
    private static let shared = ForegroundNotificationPresenter()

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
