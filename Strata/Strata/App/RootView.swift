//
//  RootView.swift
//  Strata
//
//  Created by Rohan Lingeri on 07/09/26.
//

import SwiftUI

struct RootView: View {
    @Environment(ProjectStore.self) private var store

    @State private var selectedProjectID: UUID?
    @State private var isCreatingProject = false
    @State private var editingProject: Block?
    @State private var isCreatingItem = false

    private var selectedProject: Block? {
        store.projects.first { $0.id == selectedProjectID }
    }

    var body: some View {
        NavigationSplitView {
            ProjectSidebar(selection: $selectedProjectID) {
                isCreatingProject = true
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            if let project = selectedProject {
                ProjectPage(
                    project: project,
                    allowsUndo: !isCreatingProject && editingProject == nil && !isCreatingItem,
                    onEdit: { editingProject = project },
                    onAddItem: { isCreatingItem = true },
                    onDelete: { try deleteProject(project.id) })
                // A fresh page per project, so alert state never leaks
                // from one project to the next.
                .id(project.id)
            } else {
                // The calendar grid lives here; nothing is designed for it yet.
                Color.clear
            }
        }
        .overlay {
            if isCreatingProject {
                ProjectDialog(
                    onCancel: { isCreatingProject = false },
                    onCreate: createProject)
            } else if isCreatingItem, let project = selectedProject {
                CalendarItemDialog(
                    projects: store.projects, initialProjectID: project.id,
                    calendarBlocks: { projectID in
                        guard let project = store.projects.first(where: { $0.id == projectID }) else { return [] }
                        return (try? store.blocks.calendarChildren(of: project)) ?? []
                    },
                    onCancel: { isCreatingItem = false },
                    onCreate: { kind, projectID in
                        try store.blocks.insertChild(kind, inParent: projectID, after: nil)
                        isCreatingItem = false
                    })
            } else if let project = editingProject, case let .project(content) = project.kind {
                ProjectDialog(
                    editing: content,
                    onCancel: { editingProject = nil },
                    onSave: { title, color, description in
                        try store.updateProject(id: project.id, title: title, color: color, description: description)
                        editingProject = nil
                    })
            }
        }
    }

    /// A new project opens straight away: it is selected, and its page shows.
    private func createProject(title: String, color: ProjectPalette, description: String) throws {
        let project = try store.createProject(title: title, color: color, description: description)
        isCreatingProject = false
        selectedProjectID = project.id
    }

    private func deleteProject(_ id: UUID) throws {
        try store.deleteProject(id: id)
        selectedProjectID = nil
    }
}

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "COSC2673 assignments", color: .coral, description: "")
    try! store.createProject(title: "Gym plan", color: .celery, description: "")
    try! store.createProject(title: "Thesis", color: .peach, description: "")
    return RootView()
        .environment(store)
        .environment(store.blocks)
}
