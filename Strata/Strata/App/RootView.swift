//

import SwiftUI

struct RootView: View {
    @Environment(ProjectStore.self) private var store

    @State private var selectedProjectID: UUID?
    /// The tab the New Project dialog opened on, while it's open.
    @State private var newProjectTab: ProjectDialog.Tab?
    /// The project the new item's dialog opened on, while it's open.
    @State private var newItemProjectID: UUID?
    @State private var editingItem: Block?
    @State private var newItemDays: NewItemDays?
    @State private var itemsRevision = 0
    @State private var mode = MainMode.calendar
    @State private var calendarItems: [Block] = []
    @State private var monthViewStyle = MonthViewStyle.pills
    @State private var editError: String?
    @State private var loadError: String?

    private static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"

    private var isShowingDialog: Bool {
        newProjectTab != nil || newItemProjectID != nil || editingItem != nil || newItemDays?.isSettled == true
    }

    private var selectedProject: Block? {
        store.projects.first { $0.id == selectedProjectID }
    }

    var body: some View {
        NavigationSplitView {
            ProjectSidebar(
                mode: mode, selection: $selectedProjectID, allowsShortcuts: !isShowingDialog, onOpenProject: openProject
            ) {
                newProjectTab = $0
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            switch mode {
            case .calendar:
                CalendarPane(
                    items: calendarItems,
                    style: monthViewStyle,
                    allowsNewItem: editingItem == nil && newItemProjectID == nil,
                    allowsDayOverview: !isShowingDialog,
                    newItemDays: $newItemDays,
                    onSelectItem: { editingItem = $0 },
                    onToggleTaskDone: toggleTaskDone,
                    onCreateItem: createCalendarItem)
                .focusedSceneValue(\.monthViewStyle, isShowingDialog ? nil : $monthViewStyle)
            case .project:
                projectDetail
            }
        }
        .streakBadgeDragLayer()
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $mode) {
                    ForEach(MainMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .disabled(isShowingDialog)
                .opacity(isShowingDialog ? .medium : nil)
            }
            ToolbarItem(placement: .primaryAction) {
                Text("Version \(Self.appVersion)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .toolbar(removing: .title)
        .focusedSceneValue(\.newItem, newItemAction)
        .focusedSceneValue(\.newProjectOrArea, isShowingDialog ? nil : { newProjectTab = .project })
        .onChange(of: selectedProjectID) { _, newID in
            if newID != nil { mode = .project }
        }
        .task(id: CalendarReload(mode: mode, revision: itemsRevision, projectIDs: store.projects.map(\.id))) {
            if mode == .calendar { loadCalendarItems() }
        }
        .errorAlert("Couldn't save that change", message: $editError)
        .errorAlert("Couldn't load the calendar", message: $loadError)
        .overlay {
            if let newProjectTab {
                ProjectDialog(
                    startingOn: newProjectTab,
                    areas: store.areas, projects: store.projects, defaultAreaID: store.defaultAreaID,
                    onCancel: { self.newProjectTab = nil },
                    onCreate: createProject,
                    onCreateArea: { title, parentID in
                        try store.createArea(title: title, in: parentID)
                        self.newProjectTab = nil
                    })
            } else if let newItemProjectID {
                TimelineItemDialog(
                    projects: store.projects, initialProjectID: newItemProjectID,
                    loadBlocks: calendarBlocksAcrossProjects,
                    onCancel: { self.newItemProjectID = nil },
                    onSave: { payload, projectID in
                        try store.blocks.insertChild(payload, inParent: projectID, after: nil)
                        self.newItemProjectID = nil
                        if mode == .calendar { showCalendarEdit() }
                        rememberProject(projectID)
                    })
            } else if let item = editingItem, let projectID = item.parentID {
                TimelineItemDialog(
                    projects: store.projects, initialProjectID: projectID, editing: item,
                    loadBlocks: calendarBlocksAcrossProjects,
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

    @ViewBuilder
    private var projectDetail: some View {
        if let project = selectedProject {
            ProjectPage(
                project: project,
                areas: store.areas,
                allowsUndo: !isShowingDialog,
                onSave: { title, color, description in
                    try store.updateProject(id: project.id, title: title, color: color, description: description)
                },
                onMove: { try store.moveProject(id: project.id, to: $0) },
                onAddItem: startNewItem,
                onEditItem: { editingItem = $0 },
                itemsRevision: itemsRevision,
                onDelete: { try deleteProject(project.id) })
            // A fresh page per project, so alert state never leaks between projects.
            .id(project.id)
        } else {
            Color.clear
        }
    }

    private func createCalendarItem(_ payload: BlockPayload, inProject projectID: UUID) throws {
        try store.blocks.insertChild(payload, inParent: projectID, after: nil)
        showCalendarEdit()
        rememberProject(projectID)
    }

    /// Month view has no undo, so its edits mustn't wait in the journal for the next project page.
    private func showCalendarEdit() {
        store.blocks.journal.clear()
        itemsRevision += 1
    }

    /// The item is already saved, so a failure here is reported on its own rather than as a failed create.
    private func rememberProject(_ projectID: UUID) {
        do {
            try store.setLastUsedProject(projectID)
        } catch {
            editError = error.localizedDescription
        }
    }

    private var newItemAction: (() -> Void)? {
        isShowingDialog || store.projects.isEmpty ? nil : { startNewItem() }
    }

    private func startNewItem() {
        // Drops a drag still under way across the month.
        newItemDays = nil
        newItemProjectID = (mode == .project ? selectedProject : nil)?.id ?? store.newItemProject?.id
    }

    private struct CalendarReload: Equatable {
        let mode: MainMode
        let revision: Int
        let projectIDs: [UUID]
    }

    private func calendarBlocksAcrossProjects() -> [Block] {
        do {
            return try store.calendarBlocksAcrossProjects()
        } catch {
            loadError = error.localizedDescription
            return []
        }
    }

    /// Sets the mode as well, because `onChange` doesn't fire when the project was already selected.
    private func openProject(_ id: UUID) {
        selectedProjectID = id
        mode = .project
    }

    private func finishEditing() {
        editingItem = nil
        if mode == .calendar { store.blocks.journal.clear() }
        itemsRevision += 1
    }

    private func loadCalendarItems() {
        do {
            calendarItems = try store.calendarBlocksAcrossProjects()
        } catch {
            calendarItems = []
            loadError = error.localizedDescription
        }
    }

    /// Writes first, then shows what was written, so the circle never claims a state the database doesn't have.
    /// A failure reloads the month, so a task that is gone stops showing.
    private func toggleTaskDone(_ block: Block) {
        guard case let .task(_, content) = block.payload else { return }
        do {
            let updated = try store.blocks.setDone(id: block.id, done: !content.done)
            store.blocks.journal.clear()
            calendarItems = calendarItems.map { $0.id == updated.id ? updated : $0 }
        } catch {
            editError = error.localizedDescription
            itemsRevision += 1
        }
    }

    private func createProject(title: String, color: ColorPalette, description: String, area: AreaChoice) throws {
        let project = try store.createProject(title: title, color: color, description: description, in: area)
        newProjectTab = nil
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
        .environment(try! StreakStore(database: store.database))
}
