//
//  ProjectSidebar+Rows.swift
//  Strata
//

import SwiftUI

extension ProjectSidebar {
    @ViewBuilder
    func rowView(_ row: SidebarRows.Row) -> some View {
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
                    isShownOnCalendar: mode == .calendar ? shownOnCalendar(project.id) : nil,
                    isHighlighted: isHighlighted(project.id))
                    .tag(project.id)
            }
        case .newArea:
            newAreaRow
                .moveDisabled(true)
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
            isHighlighted: isHighlighted(area.id),
            isRenaming: Binding(
                get: { renamingAreaID == area.id },
                set: { if $0 { renamingAreaID = area.id } else if renamingAreaID == area.id { renamingAreaID = nil } }),
            onToggle: {
                highlight.noteClick(on: area.id)
                toggleCollapsed(area.id)
            },
            onRename: { name in perform { try store.renameArea(id: area.id, title: name) } },
            onDelete: { areaPendingDelete = area },
            onNewAreaInside: { nameNewArea(inside: area) },
            onSetShown: { setShown($0, projectIDs) })
    }

    private var newAreaRow: some View {
        // Read now: the row clears `newArea` before it hands the name back, and mustn't clear a later one.
        let named = newArea
        return AreaRow(
            title: "",
            isExpanded: true,
            isFixed: true,
            isEmpty: true,
            isRenaming: Binding(get: { newArea != nil }, set: { if !$0, newArea?.id == named?.id { newArea = nil } }),
            onToggle: {},
            onRename: { name in perform { try store.createArea(title: name, in: named?.parentID) } },
            onDelete: {})
            .id(named?.id)
    }
}
