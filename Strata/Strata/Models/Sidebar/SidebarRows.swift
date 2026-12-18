//
//  SidebarRows.swift
//  Strata
//

import Foundation

/// The sidebar as one flat list of rows, and what dropping a dragged row between two of them means.
nonisolated struct SidebarRows: Equatable {
    enum Row: Hashable, Identifiable {
        case area(UUID)
        case project(UUID, area: UUID)
        /// The row being named by New Area, placed just before Other projects.
        case newArea(UUID)

        var id: UUID {
            switch self {
            case let .area(id), let .project(id, _), let .newArea(id): id
            }
        }
    }

    enum Move: Equatable {
        /// `index` counts the area's projects without the moved one.
        case project(UUID, toArea: UUID, index: Int)
        /// `index` counts user areas without the moved one.
        case area(UUID, toIndex: Int)
    }

    struct Area: Equatable {
        let id: UUID
        let projectIDs: [UUID]
        let isCollapsed: Bool
    }

    let rows: [Row]
    private let areas: [Area]
    private let defaultAreaID: UUID

    /// `areas` in sidebar order with Other projects last; it is left out while empty.
    init(areas: [Area], defaultAreaID: UUID, newArea: UUID? = nil) {
        let shown = areas.filter { $0.id != defaultAreaID || !$0.projectIDs.isEmpty }
        var rows: [Row] = []
        for area in shown {
            if area.id == defaultAreaID, let newArea { rows.append(.newArea(newArea)) }
            rows.append(.area(area.id))
            if !area.isCollapsed {
                rows += area.projectIDs.map { .project($0, area: area.id) }
            }
        }
        if let newArea, !shown.contains(where: { $0.id == defaultAreaID }) {
            rows.append(.newArea(newArea))
        }
        self.rows = rows
        self.areas = shown
        self.defaultAreaID = defaultAreaID
    }

    /// `destination` is the list's insertion offset, counted before the source row is removed.
    func move(from source: Int, to destination: Int) -> Move? {
        guard rows.indices.contains(source) else { return nil }
        switch rows[source] {
        case let .project(id, _):
            return projectMove(id, from: source, to: destination)
        case let .area(id) where id != defaultAreaID:
            return areaMove(id, from: source, to: destination)
        case .area, .newArea:
            return nil
        }
    }

    private func projectMove(_ id: UUID, from source: Int, to destination: Int) -> Move? {
        var remaining = rows
        remaining.remove(at: source)
        let insertion = destination > source ? destination - 1 : destination
        guard insertion > 0 else { return nil }

        switch remaining[insertion - 1] {
        case let .area(areaID):
            guard let area = area(areaID) else { return nil }
            let index = area.isCollapsed ? area.projectIDs.filter { $0 != id }.count : 0
            return .project(id, toArea: areaID, index: index)
        case let .project(aboveID, areaID):
            guard let area = area(areaID) else { return nil }
            let siblings = area.projectIDs.filter { $0 != id }
            guard let above = siblings.firstIndex(of: aboveID) else { return nil }
            return .project(id, toArea: areaID, index: above + 1)
        case .newArea:
            return nil
        }
    }

    /// The area and its project rows move as one; a drop inside another area lands just after it.
    private func areaMove(_ id: UUID, from source: Int, to destination: Int) -> Move? {
        let blockEnd = rows[(source + 1)...].firstIndex { if case .project = $0 { false } else { true } } ?? rows.endIndex
        guard !(source...blockEnd).contains(destination) else { return nil }
        let above = rows[..<destination].last { row in
            if case .project(_, let areaID) = row { return areaID != id }
            if case .area(let areaID) = row { return areaID != id }
            return false
        }
        let userAreas = areas.map(\.id).filter { $0 != defaultAreaID && $0 != id }
        let index: Int = switch above {
        case let .area(areaID), let .project(_, areaID):
            (userAreas.firstIndex(of: areaID) ?? userAreas.count - 1) + 1
        default:
            0
        }
        return .area(id, toIndex: index)
    }

    private func area(_ id: UUID) -> Area? {
        areas.first { $0.id == id }
    }
}
