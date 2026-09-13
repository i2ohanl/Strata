//
//  ContentView.swift
//  CalendarApp
//
//  Created by Rohan Lingeri on 07/09/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(ProjectStore.self) private var store

    @State private var isCreatingProject = false
    @State private var highlightedProjectID: UUID?
    @State private var highlightTask: Task<Void, Never>?

    var body: some View {
        NavigationSplitView {
            ProjectSidebar(highlightedProjectID: highlightedProjectID) {
                isCreatingProject = true
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            // The calendar grid lives here; nothing is designed for it yet.
            Color.clear
        }
        .overlay {
            if isCreatingProject {
                NewProjectDialog(
                    onCancel: { isCreatingProject = false },
                    onCreate: createProject)
            }
        }
    }

    private func createProject(title: String, color: ProjectPalette, description: String) throws {
        let project = try store.createProject(title: title, color: color, description: description)
        isCreatingProject = false
        highlight(project.id)
    }

    /// The new row is selected for a moment so the eye lands on it, then the
    /// highlight clears — selection has no further meaning until the project
    /// page exists.
    private func highlight(_ id: UUID) {
        highlightedProjectID = id
        highlightTask?.cancel()
        highlightTask = Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled, highlightedProjectID == id else { return }
            highlightedProjectID = nil
        }
    }
}

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "COSC2673 assignments", color: .coral, description: "")
    try! store.createProject(title: "Gym plan", color: .celery, description: "")
    try! store.createProject(title: "Thesis", color: .peach, description: "")
    return ContentView().environment(store)
}
