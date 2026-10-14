//
//  NotificationSchedulerTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct NotificationSchedulerTests {
    private let center = FakeNotificationCenter()

    private func notification(_ title: String, minutesFromNow: Double = 60) -> PlannedNotification {
        PlannedNotification(
            id: UUID(), fireDate: Date(timeIntervalSinceNow: minutesFromNow * 60),
            title: title, body: "Starts in 30 min")
    }

    @Test func reconcileQueuesEveryPlannedNotification() async {
        let scheduler = NotificationScheduler(center: center)
        let plan = [notification("a"), notification("b")]

        await scheduler.reconcile(plan)

        #expect(center.pending == Dictionary(uniqueKeysWithValues: plan.map { ($0.id, $0) }))
    }

    @Test func reconcileReplacesWhatWasPending() async {
        let scheduler = NotificationScheduler(center: center)
        let old = notification("old")
        let kept = notification("kept")
        await scheduler.reconcile([old, kept])

        let moved = PlannedNotification(
            id: kept.id, fireDate: kept.fireDate.addingTimeInterval(600), title: "kept", body: kept.body)
        await scheduler.reconcile([moved])

        #expect(center.pending == [moved.id: moved])
    }

    @Test func anEmptyPlanClearsEverything() async {
        let scheduler = NotificationScheduler(center: center)
        await scheduler.reconcile([notification("a")])

        await scheduler.reconcile([])

        #expect(center.pending.isEmpty)
    }

    @Test func oneFailureDoesNotStopTheRest() async {
        let scheduler = NotificationScheduler(center: center)
        let bad = notification("bad"), good = notification("good")
        center.setFailing([bad.id])

        await scheduler.reconcile([bad, good])

        #expect(center.pending == [good.id: good])
    }

    @Test func authorizationResultIsPassedThrough() async {
        let scheduler = NotificationScheduler(center: center)

        #expect(await scheduler.requestAuthorization())
        center.setAuthorization(.success(false))
        #expect(await !scheduler.requestAuthorization())
        #expect(center.authorizationRequests == 2)
    }

    @Test func aFailedAuthorizationRequestCountsAsDenied() async {
        let scheduler = NotificationScheduler(center: center)
        center.setAuthorization(.failure(FakeNotificationCenter.Failure()))

        #expect(await !scheduler.requestAuthorization())
    }

    @Test func concurrentReconcilesNeverMixTwoPlans() async {
        let scheduler = NotificationScheduler(center: center)
        let first = (0..<20).map { notification("first \($0)") }
        let second = (0..<20).map { notification("second \($0)") }

        async let a: Void = scheduler.reconcile(first)
        async let b: Void = scheduler.reconcile(second)
        _ = await (a, b)

        let ids = Set(center.pending.keys)
        #expect(ids == Set(first.map(\.id)) || ids == Set(second.map(\.id)))
    }
}
