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
        /// The row being named by New Area, placed after its sibling areas.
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
        /// `parentID` is `nil` at the top level. `index` counts the user areas there without the moved one.
        case area(UUID, into: UUID?, index: Int)
    }

    struct Area: Equatable {
        let id: UUID
        var parentID: UUID?
        let projectIDs: [UUID]
        let isCollapsed: Bool
    }

    /// An area being named; `parentID` is `nil` at the top level.
    struct NewArea: Equatable {
        let id: UUID
        var parentID: UUID?
    }

    let rows: [Row]
    /// How far each row is indented, by row id.
    let depths: [UUID: Int]
    private let areas: [Area]
    private let defaultAreaID: UUID

    /// `areas` in sidebar order with Other projects last; it is left out while empty.
    /// An area's sub-areas are listed before its projects.
    init(areas: [Area], defaultAreaID: UUID, newArea: NewArea? = nil) {
        let shown = areas.filter { $0.id != defaultAreaID || !$0.projectIDs.isEmpty }
        let siblings = Dictionary(grouping: shown.filter { $0.id != defaultAreaID }, by: \.parentID)
        var rows: [Row] = []
        var depths: [UUID: Int] = [:]

        func add(_ row: Row, _ depth: Int) {
            rows.append(row)
            depths[row.id] = depth
        }
        func addBranch(_ area: Area, _ depth: Int) {
            add(.area(area.id), depth)
            guard !area.isCollapsed else { return }
            addAreas(under: area.id, depth + 1)
            for projectID in area.projectIDs { add(.project(projectID, area: area.id), depth + 1) }
        }
        func addAreas(under parentID: UUID?, _ depth: Int) {
            for area in siblings[parentID] ?? [] { addBranch(area, depth) }
            if let newArea, newArea.parentID == parentID { add(.newArea(newArea.id), depth) }
        }
        addAreas(under: nil, 0)
        if let defaultArea = shown.first(where: { $0.id == defaultAreaID }) { addBranch(defaultArea, 0) }

        self.rows = rows
        self.depths = depths
        self.areas = shown
        self.defaultAreaID = defaultAreaID
    }

    // MARK: Moving the keyboard highlight

    /// `nil` at the end, and for a row that isn't shown.
    func rowID(after id: UUID) -> UUID? { rowID(id, offsetBy: 1) }

    func rowID(before id: UUID) -> UUID? { rowID(id, offsetBy: -1) }

    var firstRowID: UUID? { highlightableIDs.first }
    var lastRowID: UUID? { highlightableIDs.last }

    /// The row itself, or the closest area around it that isn't hidden by a collapsed one.
    func nearestShownRowID(to id: UUID) -> UUID? {
        var candidate: UUID? = id
        while let current = candidate, !highlightableIDs.contains(current) {
            candidate = areas.first { $0.projectIDs.contains(current) }?.id ?? area(current)?.parentID
        }
        return candidate
    }

    private func rowID(_ id: UUID, offsetBy offset: Int) -> UUID? {
        let ids = highlightableIDs
        guard let index = ids.firstIndex(of: id), ids.indices.contains(index + offset) else { return nil }
        return ids[index + offset]
    }

    /// The row being named is left out: its text field has the keyboard.
    private var highlightableIDs: [UUID] {
        rows.compactMap { row in
            if case .newArea = row { nil } else { row.id }
        }
    }

    // MARK: Dragging

    /// `destination` is the list's insertion offset, counted before the source row is removed.
    /// The list reports the lines just above and below the source as the same one, so a row dropped there
    /// still joins an area ending just above it.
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

    /// An area and everything under it move as one: inside the open area just above the drop,
    /// or after the collapsed area, or the area of the project, just above it.
    private func areaMove(_ id: UUID, from source: Int, to destination: Int) -> Move? {
        let destination = destination == source + 1 ? source : destination
        let depth = depths[id] ?? 0
        let branchEnd = rows[(source + 1)...].firstIndex { (depths[$0.id] ?? 0) <= depth } ?? rows.endIndex
        guard !(source + 1...branchEnd).contains(destination) else { return nil }
        guard destination > 0 else { return areaMove(id, into: nil, after: nil) }

        switch rows[destination - 1] {
        case let .area(aboveID), let .project(_, aboveID):
            guard let above = area(aboveID) else { return nil }
            if above.id == defaultAreaID {
                return areaMove(id, into: nil, after: siblings(of: id, in: nil).last)
            }
            if rows[destination - 1] == .area(aboveID), !above.isCollapsed {
                return areaMove(id, into: aboveID, after: nil)
            }
            return areaMove(id, into: above.parentID, after: aboveID)
        case .newArea:
            return nil
        }
    }

    /// `nil` when the area is already there.
    private func areaMove(_ id: UUID, into parentID: UUID?, after previousID: UUID?) -> Move? {
        let siblings = siblings(of: id, in: parentID)
        let index = previousID.flatMap { siblings.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        let current = areas.filter { $0.parentID == parentID }.firstIndex { $0.id == id }
        return index == current ? nil : .area(id, into: parentID, index: index)
    }

    private func siblings(of id: UUID, in parentID: UUID?) -> [UUID] {
        areas.filter { $0.parentID == parentID && $0.id != defaultAreaID && $0.id != id }.map(\.id)
    }

    private func area(_ id: UUID) -> Area? {
        areas.first { $0.id == id }
    }
}
