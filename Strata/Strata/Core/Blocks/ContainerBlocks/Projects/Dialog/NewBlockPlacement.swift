//
//  NewBlockPlacement.swift
//  Strata
//

import Foundation

/// Where a new project or area lands in the sidebar, with every area open.
nonisolated struct NewBlockPlacement: Equatable {
    enum Destination: Equatable {
        case project(inArea: UUID)
        /// The project's area is being created with it, at the top level.
        case projectInNewArea
        /// `nil` is the top level.
        case area(inside: UUID?)
    }

    struct Entry: Equatable, Identifiable {
        let row: SidebarRows.Row
        let depth: Int

        var id: UUID { row.id }
    }

    let above: [Entry]
    let below: [Entry]
    let depth: Int

    /// `areas` in sidebar order, Other projects last.
    init(areas: [SidebarRows.Area], defaultAreaID: UUID, destination: Destination) {
        let newBlockID = UUID()
        var projectAreaID: UUID?
        var newArea: SidebarRows.NewArea?
        switch destination {
        case let .project(areaID): projectAreaID = areaID
        case .projectInNewArea: newArea = SidebarRows.NewArea(id: Self.newAreaID)
        case let .area(parentID): newArea = SidebarRows.NewArea(id: newBlockID, parentID: parentID)
        }

        let opened = areas.map { area in
            SidebarRows.Area(
                id: area.id, parentID: area.parentID,
                projectIDs: area.projectIDs + (area.id == projectAreaID ? [newBlockID] : []),
                isCollapsed: false)
        }
        let rows = SidebarRows(areas: opened, defaultAreaID: defaultAreaID, newArea: newArea)
        let entries = rows.rows.map { Entry(row: $0, depth: rows.depths[$0.id] ?? 0) }

        if let index = entries.firstIndex(where: { $0.id == newBlockID }) {
            above = Array(entries[..<index])
            below = Array(entries[(index + 1)...])
            depth = entries[index].depth
        } else {
            let split = entries.firstIndex { $0.id == Self.newAreaID }.map { $0 + 1 } ?? entries.endIndex
            above = Array(entries[..<split])
            below = Array(entries[split...])
            depth = split > 0 ? entries[split - 1].depth + 1 : 0
        }
    }

    /// Constant, so the row keeps its identity while the area's name is typed.
    static let newAreaID = UUID()
}
