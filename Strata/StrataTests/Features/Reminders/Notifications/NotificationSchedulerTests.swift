//
//  NotificationSchedulerTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct NotificationSchedulerTests {
    private let queue = FakeNotificationQueue()

    private func notification(_ title: String, minutesFromNow: Double = 60) -> PlannedReminder {
        PlannedReminder(
            id: UUID(), fireDate: Date(timeIntervalSinceNow: minutesFromNow * 60),
            title: title, body: "Starts in 30 min")
    }

    @Test func replacePendingQueuesEveryPlannedReminder() async {
        let scheduler = NotificationScheduler(queue: queue)
        let plan = [notification("a"), notification("b")]

        await scheduler.replacePending(with: plan)

        #expect(queue.pending == Dictionary(uniqueKeysWithValues: plan.map { ($0.id, $0) }))
    }

    @Test func replacePendingReplacesWhatWasPending() async {
        let scheduler = NotificationScheduler(queue: queue)
        let old = notification("old")
        let kept = notification("kept")
        await scheduler.replacePending(with: [old, kept])

        let moved = PlannedReminder(
            id: kept.id, fireDate: kept.fireDate.addingTimeInterval(600), title: "kept", body: kept.body)
        await scheduler.replacePending(with: [moved])

        #expect(queue.pending == [moved.id: moved])
    }

    @Test func anEmptyPlanClearsEverything() async {
        let scheduler = NotificationScheduler(queue: queue)
        await scheduler.replacePending(with: [notification("a")])

        await scheduler.replacePending(with: [])

        #expect(queue.pending.isEmpty)
    }

    @Test func oneFailureDoesNotStopTheRest() async {
        let scheduler = NotificationScheduler(queue: queue)
        let bad = notification("bad"), good = notification("good")
        queue.setFailing([bad.id])

        await scheduler.replacePending(with: [bad, good])

        #expect(queue.pending == [good.id: good])
    }

    @Test func authorizationResultIsPassedThrough() async {
        let scheduler = NotificationScheduler(queue: queue)

        #expect(await scheduler.requestAuthorization())
        queue.setAuthorization(.success(false))
        #expect(await !scheduler.requestAuthorization())
        #expect(queue.authorizationRequests == 2)
    }

    @Test func aFailedAuthorizationRequestCountsAsDenied() async {
        let scheduler = NotificationScheduler(queue: queue)
        queue.setAuthorization(.failure(FakeNotificationQueue.Failure()))

        #expect(await !scheduler.requestAuthorization())
    }

    @Test func concurrentReconcilesNeverMixTwoPlans() async {
        let scheduler = NotificationScheduler(queue: queue)
        let first = (0..<20).map { notification("first \($0)") }
        let second = (0..<20).map { notification("second \($0)") }

        async let a: Void = scheduler.replacePending(with: first)
        async let b: Void = scheduler.replacePending(with: second)
        _ = await (a, b)

        let ids = Set(queue.pending.keys)
        #expect(ids == Set(first.map(\.id)) || ids == Set(second.map(\.id)))
    }
}
