//
//  NotificationSync.swift
//  Strata
//

import AppKit
import Foundation
import GRDB
import os

/// Replans whenever the stored events and tasks change, and whenever the app
/// comes to the front, since the passing of time changes the plan too.
final class NotificationSync {
    private let database: AppDatabase
    private let scheduler: NotificationScheduler
    private let policy: any ReminderPolicy
    private let now: @Sendable () -> Date
    private let log = Logger(subsystem: "com.rohan.Strata", category: "notifications")
    private var tasks: [Task<Void, Never>] = []

    init(
        database: AppDatabase,
        scheduler: NotificationScheduler = NotificationScheduler(),
        policy: any ReminderPolicy = BuiltInReminderPolicy(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.database = database
        self.scheduler = scheduler
        self.policy = policy
        self.now = now
    }

    func start() {
        guard tasks.isEmpty else { return }

        let now = now
        let observation = ValueObservation
            .tracking { db in try db.reminderInputs(startingFrom: Self.earliestStartDate(now: now())) }
            .removeDuplicates()

        tasks.append(Task { [weak self, database] in
            do {
                for try await inputs in observation.values(
                    in: database.dbQueue, bufferingPolicy: .bufferingNewest(1)) {
                    await self?.replan(inputs)
                }
            } catch {
                self?.log.error("Watching blocks for notifications stopped: \(error)")
            }
        })

        tasks.append(Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(
                named: NSApplication.didBecomeActiveNotification) {
                await self?.refresh()
            }
        })
    }

    func stop() {
        tasks.forEach { $0.cancel() }
        tasks = []
    }

    func refresh() async {
        do {
            let earliest = Self.earliestStartDate(now: now())
            let inputs = try await database.dbQueue.read { try $0.reminderInputs(startingFrom: earliest) }
            await replan(inputs)
        } catch {
            log.error("Could not read blocks for notifications: \(error)")
        }
    }

    private func replan(_ inputs: ReminderInputs) async {
        let plan = ReminderPlanner.plan(
            blocks: inputs.blocks, now: now(), policy: policy, homeZone: inputs.homeZone)
        await scheduler.replacePending(with: plan)
    }

    /// Yesterday, to allow for blocks stored in a zone ahead of this one.
    private static func earliestStartDate(now: Date) -> CalendarDate {
        CalendarDate(now).adding(days: -1)
    }
}
