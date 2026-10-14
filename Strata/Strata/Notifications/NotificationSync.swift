//
//  NotificationSync.swift
//  Strata
//

import AppKit
import Foundation
import GRDB
import os

/// Keeps the system's pending notifications in step with the database.
///
/// It watches the blocks and, whenever the events and tasks that could be
/// reminded about differ from last time, plans afresh and has the scheduler
/// replace what's pending. Nothing that edits blocks has to tell it — create,
/// delete, tick, undo and redo all show up as a changed table. A write that
/// changes nothing a reminder depends on, such as typing in a note, leaves the
/// result equal and does no further work.
///
/// The plan also depends on the clock, which no write changes: a day passing
/// moves the window of reminders that fit in the system's 64. So it is also
/// recomputed whenever the app comes to the front.
final class NotificationSync {
    private let database: AppDatabase
    private let scheduler: NotificationScheduler
    private let settings: any NotificationSettings
    private let now: @Sendable () -> Date
    private let log = Logger(subsystem: "com.rohan.Strata", category: "notifications")
    private var tasks: [Task<Void, Never>] = []

    init(
        database: AppDatabase,
        scheduler: NotificationScheduler = NotificationScheduler(),
        settings: any NotificationSettings = BuiltInNotificationSettings(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.database = database
        self.scheduler = scheduler
        self.settings = settings
        self.now = now
    }

    /// Starts watching. The first plan is made straight away.
    func start() {
        guard tasks.isEmpty else { return }

        // The closure runs again on every change, so "today" is read afresh.
        let now = now
        let observation = ValueObservation
            .tracking { db in try db.notificationInputs(startingFrom: Self.cutoff(now())) }
            .removeDuplicates()

        tasks.append(Task { [weak self, database] in
            do {
                // Keeping only the newest value: if the planner falls behind,
                // a burst of changes collapses into one plan.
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

    /// Plans again from what's stored now, whether or not anything changed.
    func refresh() async {
        do {
            let today = Self.cutoff(now())
            let inputs = try await database.dbQueue.read { try $0.notificationInputs(startingFrom: today) }
            await replan(inputs)
        } catch {
            log.error("Could not read blocks for notifications: \(error)")
        }
    }

    private func replan(_ inputs: NotificationInputs) async {
        let plan = NotificationPlanner.plan(
            blocks: inputs.blocks, now: now(), settings: settings, homeZone: inputs.homeZone)
        await scheduler.reconcile(plan)
    }

    /// The earliest start date worth reading: the day before today, which
    /// leaves room for a block in a zone ahead of this one.
    private static func cutoff(_ now: Date) -> CalendarDate {
        CalendarDate(now).adding(days: -1)
    }
}
