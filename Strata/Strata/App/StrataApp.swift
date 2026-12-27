//

import SwiftUI

@main
struct StrataApp: App {
    @State private var projectStore: ProjectStore
    @State private var streakStore: StreakStore
    @State private var notificationSync: NotificationSync?

    init() {
        // A local-first app with no database has nothing to show; failing loudly beats silently dropping every write.
        do {
            let store = try ProjectStore(database: try AppDatabase.onDisk())
            _projectStore = State(initialValue: store)
            _streakStore = State(initialValue: try StreakStore(database: store.database))
            _notificationSync = State(initialValue: Self.startNotifications(database: store.blocks.database))
        } catch {
            fatalError("Could not open the calendar database: \(error)")
        }
    }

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
        WindowGroup(RunEnvironment.appName) {
            RootView()
                .environment(projectStore)
                .environment(projectStore.blocks)
                .environment(streakStore)
                // Dark only: the colour tiers are tuned for it.
                .preferredColorScheme(.dark)
        }
        .commands {
            NewItemCommands()
            UndoCommands()
            MonthViewCommands()
            AreaCommands()
        }
    }
}
