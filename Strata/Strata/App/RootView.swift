//

import SwiftUI

struct RootView: View {
    @Environment(ProjectStore.self) private var store

    @State private var selectedProjectID: UUID?
    @State private var isCreatingProject = false
    @State private var isCreatingItem = false
    @State private var editingItem: Block?
    @State private var newItemDays: NewItemDays?
    @State private var newItemDraft: CalendarItemDraft?
    /// One id for the placeholder, so it isn't redrawn as a new item on every keystroke.
    @State private var newItemPlaceholderID = UUID()
    @State private var itemsRevision = 0
    @State private var mode = MainMode.calendar
    @State private var calendarItems: [Block] = []
    @State private var monthViewStyle = MonthViewStyle.pills
    @State private var editError: String?
    @State private var loadError: String?

    private static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"

    private var isShowingDialog: Bool {
        isCreatingProject || isCreatingItem || editingItem != nil || newItemDays?.isSettled == true
    }

    private var selectedProject: Block? {
        store.projects.first { $0.id == selectedProjectID }
    }

    var body: some View {
        NavigationSplitView {
            ProjectSidebar(mode: mode, selection: $selectedProjectID, onOpenProject: openProject) {
                isCreatingProject = true
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            switch mode {
            case .calendar:
                MonthCalendarView(
                    blocks: calendarItems.filter { block in
                        block.parentID.map { !store.hiddenCalendarProjectIDs.contains($0) } ?? true
                    } + newItemPlaceholder,
                    projects: store.projects,
                    style: monthViewStyle,
                    onSelectItem: { if $0.id != newItemPlaceholderID { editingItem = $0 } },
                    onToggleTaskDone: { if $0.id != newItemPlaceholderID { toggleTaskDone($0) } },
                    newItemDays: Binding(
                        get: { newItemDays },
                        set: { days in
                            guard days == nil || !store.projects.isEmpty, editingItem == nil else { return }
                            newItemDays = days
                            if days == nil { newItemDraft = nil }
                        }),
                    newItemForm: newItemForm(on:))
                .focusedSceneValue(\.monthViewStyle, isShowingDialog ? nil : $monthViewStyle)
            case .project:
                projectDetail
            }
        }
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
        .focusedSceneValue(\.newProjectOrArea, isShowingDialog ? nil : { isCreatingProject = true })
        .onChange(of: selectedProjectID) { _, newID in
            if newID != nil { mode = .project }
        }
        .task(id: CalendarReload(mode: mode, revision: itemsRevision, projectIDs: store.projects.map(\.id))) {
            if mode == .calendar { loadCalendarItems() }
        }
        .errorAlert("Couldn't save that change", message: $editError)
        .errorAlert("Couldn't load the calendar", message: $loadError)
        .overlay {
            if isCreatingProject {
                ProjectDialog(
                    areas: store.areas, defaultAreaID: store.defaultAreaID,
                    onCancel: { isCreatingProject = false },
                    onCreate: createProject,
                    onCreateArea: { title, parentID in
                        try store.createArea(title: title, in: parentID)
                        isCreatingProject = false
                    })
            } else if isCreatingItem, let project = selectedProject {
                CalendarItemDialog(
                    projects: store.projects, initialProjectID: project.id,
                    calendarBlocks: calendarBlocks(inProject:),
                    onCancel: { isCreatingItem = false },
                    onSave: { payload, projectID in
                        try store.blocks.insertChild(payload, inParent: projectID, after: nil)
                        isCreatingItem = false
                        rememberProject(projectID)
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
                onAddItem: { isCreatingItem = true },
                onEditItem: { editingItem = $0 },
                itemsRevision: itemsRevision,
                onDelete: { try deleteProject(project.id) })
            // A fresh page per project, so alert state never leaks between projects.
            .id(project.id)
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private func newItemForm(on days: NewItemDays) -> some View {
        if let project = store.newItemProject {
            CalendarItemDialog(
                projects: store.projects, initialProjectID: project.id, type: .event,
                day: days.first, through: days.last, blankTimes: days.hasBlankTimes,
                presentation: .anchored,
                calendarBlocks: { _ in [] },
                onCancel: closeNewItem,
                onSave: { payload, projectID in
                    try store.blocks.insertChild(payload, inParent: projectID, after: nil)
                    closeNewItem()
                    store.blocks.journal.clear()
                    itemsRevision += 1
                    rememberProject(projectID)
                },
                onDraftChange: { newItemDraft = $0 })
        }
    }

    /// The new item drawn in the month as it will look, until it is created or dropped.
    /// While a drag is under way there is no form yet, so the draft comes from the dragged days.
    private var newItemPlaceholder: [Block] {
        let dragDraft = newItemDays.flatMap { days in
            store.newItemProject.map {
                CalendarItemDraft(type: .event, projectID: $0.id, on: days.first, through: days.last,
                                  blankTimes: days.hasBlankTimes)
            }
        }
        guard let draft = newItemDraft ?? dragDraft,
              case let .project(content)? = store.projects.first(where: { $0.id == draft.projectID })?.payload,
              let payload = draft.previewPayload(projectColor: content.color)
        else { return [] }
        return [Block(id: newItemPlaceholderID, ownerID: newItemPlaceholderID, parentID: draft.projectID,
                      payload: payload, updatedAt: Date())]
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
        isShowingDialog || store.projects.isEmpty ? nil : { startNewItemToday() }
    }

    private func startNewItemToday() {
        mode = .calendar
        newItemDays = NewItemDays(on: CalendarDate(Date()), hasBlankTimes: true)
    }

    private func closeNewItem() {
        newItemDays = nil
        newItemDraft = nil
    }

    private struct CalendarReload: Equatable {
        let mode: MainMode
        let revision: Int
        let projectIDs: [UUID]
    }

    private func calendarBlocks(inProject projectID: UUID) -> [Block] {
        guard let project = store.projects.first(where: { $0.id == projectID }) else { return [] }
        return (try? store.blocks.calendarChildren(of: project)) ?? []
    }

    /// Sets the mode as well, because `onChange` doesn't fire when the project was already selected.
    private func openProject(_ id: UUID) {
        selectedProjectID = id
        mode = .project
    }

    private func finishEditing() {
        editingItem = nil
        // Month view has no undo, so its edits mustn't wait in the journal for the next project page.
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
