//
//  StrataApp.swift
//  Strata
//
//  Created by Rohan Lingeri on 07/09/26.
//

import SwiftUI

@main
struct StrataApp: App {
    @State private var projectStore: ProjectStore
    @State private var notificationSync: NotificationSync?

    init() {
        // A local-first app with no database has nothing to show; failing
        // loudly here beats a blank window that silently drops every write.
        do {
            let store = try ProjectStore(database: try AppDatabase.onDisk())
            _projectStore = State(initialValue: store)
            _notificationSync = State(initialValue: Self.startNotifications(database: store.blocks.database))
        } catch {
            fatalError("Could not open the calendar database: \(error)")
        }
    }

    /// Asks for permission to notify and starts keeping reminders in step
    /// with the blocks. Does nothing in a test run, which is hosted by this
    /// app and mustn't raise a permission prompt or queue real notifications.
    private static func startNotifications(database: AppDatabase) -> NotificationSync? {
        guard !RunEnvironment.isRunningTests else { return nil }

        ForegroundNotificationPresenter.install()
        let scheduler = NotificationScheduler()
        let sync = NotificationSync(database: database, scheduler: scheduler)
        Task {
            _ = await scheduler.requestAuthorization()
            sync.start()
        }
        return sync
    }

    var body: some Scene {
        WindowGroup("Calendar") {
            RootView()
                .environment(projectStore)
                .environment(projectStore.blocks)
                // Dark only, whatever the system is set to — the colour tiers
                // are tuned for it (see `Color+Base.swift`).
                .preferredColorScheme(.dark)
        }
        .commands { UndoCommands() }
    }
}
