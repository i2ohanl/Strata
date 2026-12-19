//
//  ProjectSidebar.swift
//  Strata
//

import SwiftUI

struct ProjectSidebar: View {
    @Environment(ProjectStore.self) private var store

    let mode: MainMode
    @Binding var selection: UUID?
    var onOpenProject: (UUID) -> Void
    var onNewProject: () -> Void

    @State private var errorMessage: String?
    /// A fresh id per New Area, so the list never hands back the last attempt's row.
    @State private var newArea: SidebarRows.NewArea?
    @State private var renamingAreaID: UUID?
    @State private var areaPendingDelete: Block?

    var body: some View {
        VStack(spacing: 0) {
            List(selection: rowSelection) {
                let rows = sidebarRows
                ForEach(rows.rows) { row in
                    rowView(row)
                        .padding(.leading, CGFloat(rows.depths[row.id] ?? 0) * Self.indent)
                }
                .onMove { source, destination in
                    guard let first = source.first, let move = rows.move(from: first, to: destination) else { return }
                    withAnimation(.snappy) { perform { try apply(move) } }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.danger)
                }
            }
            .listStyle(.sidebar)

            Divider()

            Menu {
                Button("New Project", action: onNewProject)
                Button("New Area") { newArea = SidebarRows.NewArea(id: UUID()) }
            } label: {
                Label("New", systemImage: "plus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(HoverButtonStyle())
            .padding(10)
        }
        .onAppear(perform: load)
        .alert(
            "Delete “\(areaPendingDelete?.areaTitle ?? "")”?",
            isPresented: Binding(get: { areaPendingDelete != nil }, set: { if !$0 { areaPendingDelete = nil } })
        ) {
            Button("Delete", role: .destructive) {
                if let area = areaPendingDelete { perform { try store.deleteArea(id: area.id) } }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The area is removed for good.")
        }
    }

    private var sidebarRows: SidebarRows {
        SidebarRows(
            areas: store.areas.map { area in
                SidebarRows.Area(
                    id: area.id,
                    parentID: area.parentID,
                    projectIDs: store.projects(in: area).map(\.id),
                    isCollapsed: store.collapsedAreaIDs.contains(area.id))
            },
            defaultAreaID: store.defaultAreaID,
            newArea: newArea)
    }

    @ViewBuilder
    private func rowView(_ row: SidebarRows.Row) -> some View {
        switch row {
        case let .area(id):
            if let area = store.areas.first(where: { $0.id == id }) {
                // Not `.moveDisabled` for Other projects: that also refuses drops just above it, under an empty area.
                // `SidebarRows` ignores a drag of Other projects instead.
                areaRow(area)
            }
        case let .project(id, _):
            if let project = store.projects.first(where: { $0.id == id }) {
                ProjectRow(
                    project: project,
                    isShownOnCalendar: mode == .calendar ? shownOnCalendar(project.id) : nil)
                    .tag(project.id)
            }
        case .newArea:
            newAreaRow
                .moveDisabled(true)
        }
    }

    private func apply(_ move: SidebarRows.Move) throws {
        switch move {
        case let .project(id, areaID, index):
            try store.moveProject(id: id, toArea: areaID, at: index)
        case let .area(id, parentID, index):
            try store.moveArea(id: id, into: parentID, at: index)
        }
    }

    private func areaRow(_ area: Block) -> some View {
        let isExpanded = !store.collapsedAreaIDs.contains(area.id)
        let projectIDs = store.projectsInBranch(of: area).map(\.id)
        return AreaRow(
            title: area.areaTitle ?? "",
            isExpanded: isExpanded,
            isFixed: area.id == store.defaultAreaID,
            isEmpty: area.children.isEmpty,
            filterState: filterState(of: projectIDs),
            isRenaming: Binding(
                get: { renamingAreaID == area.id },
                set: { renamingAreaID = $0 ? area.id : nil }),
            onToggle: { withAnimation(.snappy) { perform { try store.setCollapsed(isExpanded, areaID: area.id) } } },
            onRename: { name in perform { try store.renameArea(id: area.id, title: name) } },
            onDelete: { areaPendingDelete = area },
            onNewAreaInside: { nameNewArea(inside: area) },
            onSetShown: { setShown($0, projectIDs) })
    }

    private var newAreaRow: some View {
        // Read now: the row clears `newArea` before it hands the name back.
        let parentID = newArea?.parentID
        return AreaRow(
            title: "",
            isExpanded: true,
            isFixed: true,
            isEmpty: true,
            isRenaming: Binding(get: { newArea != nil }, set: { if !$0 { newArea = nil } }),
            onToggle: {},
            onRename: { name in perform { try store.createArea(title: name, in: parentID) } },
            onDelete: {})
            .id(newArea?.id)
    }

    private func nameNewArea(inside area: Block) {
        withAnimation(.snappy) {
            perform { try store.setCollapsed(false, areaID: area.id) }
            newArea = SidebarRows.NewArea(id: UUID(), parentID: area.id)
        }
    }

    /// Per level: puts a row's colour bar or chevron under its area's name.
    private static let indent: CGFloat = 16

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// In the calendar no row stays selected, so a click on any row, the current project's included, opens it.
    private var rowSelection: Binding<UUID?> {
        switch mode {
        case .project:
            $selection
        case .calendar:
            Binding(get: { nil }, set: { id in if let id { onOpenProject(id) } })
        }
    }

    private func filterState(of projectIDs: [UUID]) -> CalendarFilterState? {
        mode == .calendar && !projectIDs.isEmpty ? store.calendarFilterState(of: projectIDs) : nil
    }

    private func shownOnCalendar(_ projectID: UUID) -> Binding<Bool> {
        Binding(
            get: { !store.hiddenCalendarProjectIDs.contains(projectID) },
            set: { setShown($0, [projectID]) })
    }

    private func setShown(_ shown: Bool, _ projectIDs: [UUID]) {
        do {
            try store.setShownOnCalendar(shown, projectIDs: projectIDs)
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't save the calendar filter: \(error.localizedDescription)"
        }
    }

    private func load() {
        do {
            try store.load()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load projects: \(error.localizedDescription)"
        }
    }
}
