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
    @State private var isCreatingItem = false
    /// The event, task or cloud open in the edit popup.
    @State private var editingItem: Block?
    @State private var itemsRevision = 0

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
                    allowsUndo: !isCreatingProject && !isCreatingItem && editingItem == nil,
                    onSave: { title, color, description in
                        try store.updateProject(id: project.id, title: title, color: color, description: description)
                    },
                    onAddItem: { isCreatingItem = true },
                    onEditItem: { editingItem = $0 },
                    itemsRevision: itemsRevision,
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
                    calendarBlocks: calendarBlocks(inProject:),
                    onCancel: { isCreatingItem = false },
                    onSave: { payload, projectID in
                        try store.blocks.insertChild(payload, inParent: projectID, after: nil)
                        isCreatingItem = false
                    })
            } else if let item = editingItem, let projectID = item.parentID {
                CalendarItemDialog(
                    projects: store.projects, initialProjectID: projectID, editing: item,
                    calendarBlocks: calendarBlocks(inProject:),
                    onCancel: { editingItem = nil },
                    onSave: { payload, _ in
                        try store.blocks.updateCalendarItem(id: item.id, to: payload)
                        finishEditing()
                    },
                    onDelete: {
                        try store.blocks.deleteChild(item.id)
                        finishEditing()
                    })
            }
        }
    }

    private func calendarBlocks(inProject projectID: UUID) -> [Block] {
        guard let project = store.projects.first(where: { $0.id == projectID }) else { return [] }
        return (try? store.blocks.calendarChildren(of: project)) ?? []
    }

    /// Closes the edit popup and has the page show what was written.
    private func finishEditing() {
        editingItem = nil
        itemsRevision += 1
    }

    /// A new project opens straight away: it is selected, and its page shows.
    private func createProject(title: String, color: ColorPalette, description: String) throws {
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
