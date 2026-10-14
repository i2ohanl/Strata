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

    init() {
        // A local-first app with no database has nothing to show; failing
        // loudly here beats a blank window that silently drops every write.
        do {
            _projectStore = State(initialValue: try ProjectStore(database: try AppDatabase.onDisk()))
        } catch {
            fatalError("Could not open the calendar database: \(error)")
        }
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
