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
    @State private var newAreaSession: UUID?
    @State private var renamingAreaID: UUID?
    @State private var areaPendingDelete: Block?

    var body: some View {
        VStack(spacing: 0) {
            List(selection: rowSelection) {
                let rows = sidebarRows
                ForEach(rows.rows) { row in
                    rowView(row)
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
                Button("New Area") { newAreaSession = UUID() }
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
            "Delete “\(areaPendingDelete.map(areaTitle) ?? "")”?",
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
                    projectIDs: store.projects(in: area).map(\.id),
                    isCollapsed: store.collapsedAreaIDs.contains(area.id))
            },
            defaultAreaID: store.defaultAreaID,
            newArea: newAreaSession)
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
                    .padding(.leading, Self.projectIndent)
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
        case let .area(id, index):
            try store.moveArea(id: id, to: index)
        }
    }

    private func areaRow(_ area: Block) -> some View {
        let isExpanded = !store.collapsedAreaIDs.contains(area.id)
        let projectIDs = store.projects(in: area).map(\.id)
        return AreaRow(
            title: areaTitle(area),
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
            onSetShown: { setShown($0, projectIDs) })
    }

    private var newAreaRow: some View {
        AreaRow(
            title: "",
            isExpanded: true,
            isFixed: true,
            isEmpty: true,
            isRenaming: Binding(get: { newAreaSession != nil }, set: { if !$0 { newAreaSession = nil } }),
            onToggle: {},
            onRename: { name in perform { try store.createArea(title: name) } },
            onDelete: {})
            .id(newAreaSession)
    }

    /// Puts a project's colour bar under its area's name.
    private static let projectIndent: CGFloat = 16

    private func areaTitle(_ area: Block) -> String {
        guard case let .area(content) = area.payload else { return "" }
        return content.title
    }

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
