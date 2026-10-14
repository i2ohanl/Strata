//
//  FakeNotificationCenter.swift
//  StrataTests
//

import Foundation
@testable import Strata

/// A stand-in notification centre that keeps what it's given, in the way the
/// real one does: `add` replaces a pending notification with the same id.
/// Lock-guarded, since `NotificationScheduler` calls it from its own actor.
final class FakeNotificationCenter: NotificationCenterScheduling, @unchecked Sendable {
    struct Failure: Error {}

    private let lock = NSLock()
    private var _pending: [UUID: PlannedNotification] = [:]
    private var _authorizationRequests = 0
    private var _removeAllCount = 0
    private var _authorizationResult: Result<Bool, any Error> = .success(true)
    private var _failingIDs: Set<UUID> = []

    var pending: [UUID: PlannedNotification] { lock.withLock { _pending } }
    /// How many times everything was cleared — once per `reconcile`.
    var removeAllCount: Int { lock.withLock { _removeAllCount } }
    var authorizationRequests: Int { lock.withLock { _authorizationRequests } }

    func setAuthorization(_ result: Result<Bool, any Error>) { lock.withLock { _authorizationResult = result } }
    func setFailing(_ ids: Set<UUID>) { lock.withLock { _failingIDs = ids } }

    func requestAuthorization() async throws -> Bool {
        let result = lock.withLock {
            _authorizationRequests += 1
            return _authorizationResult
        }
        return try result.get()
    }

    func removeAllPending() async {
        lock.withLock {
            _removeAllCount += 1
            _pending = [:]
        }
    }

    func add(_ notification: PlannedNotification) async throws {
        try lock.withLock {
            if _failingIDs.contains(notification.id) { throw Failure() }
            _pending[notification.id] = notification
        }
    }
}
