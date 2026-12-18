//
//  ProjectStore+Areas.swift
//  Strata
//

import Foundation
import GRDB

extension ProjectStore {
    var defaultArea: Block? {
        areas.first { $0.id == defaultAreaID }
    }

    /// In the area's `children` order, since `projects` is kept in sidebar order.
    func projects(in area: Block) -> [Block] {
        projects.filter { $0.parentID == area.id }
    }

    /// A blank name isn't saved; the caller treats `nil` as cancelled.
    @discardableResult
    func createArea(title: String) throws -> Block? {
        guard let title = title.trimmedOrNil else { return nil }
        let area = Block(ownerID: ownerID, payload: .area(AreaContent(title: title)), updatedAt: .nowForStorage)
        let order = userAreaIDs + [area.id]

        let record = try BlockRecord(area)
        try database.dbQueue.write { db in
            try record.insert(db)
            try db.setSettingIDs(Self.areaOrderKey, order)
        }

        areas.insert(area, at: max(areas.count - 1, 0))
        return area
    }

    func renameArea(id: UUID, title: String) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaIsFixed }
        guard let title = title.trimmedOrNil else { return }
        guard var area = areas.first(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
        area.payload = .area(AreaContent(title: title))
        area.updatedAt = .nowForStorage

        let record = try BlockRecord(area)
        try database.dbQueue.write { db in
            try record.update(db)
        }
        replaceArea(area)
    }

    func deleteArea(id: UUID) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaIsFixed }
        guard let area = areas.first(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
        guard area.children.isEmpty else { throw ProjectStoreError.areaNotEmpty(id) }
        let order = userAreaIDs.filter { $0 != id }
        let collapsed = collapsedAreaIDs.subtracting([id])

        try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
            try db.setSettingIDs(Self.areaOrderKey, order)
            try db.setSettingIDs(Self.collapsedAreasKey, Array(collapsed))
        }

        areas.removeAll { $0.id == id }
        collapsedAreaIDs = collapsed
    }

    func setCollapsed(_ collapsed: Bool, areaID: UUID) throws {
        var ids = collapsedAreaIDs
        if collapsed { ids.insert(areaID) } else { ids.remove(areaID) }
        let stored = areas.map(\.id).filter(ids.contains)
        try database.dbQueue.write { db in
            try db.setSettingIDs(Self.collapsedAreasKey, stored)
        }
        collapsedAreaIDs = ids
    }

    /// `index` counts the target area's projects without the one being moved. Opens the target if collapsed.
    func moveProject(id: UUID, toArea areaID: UUID, at index: Int) throws {
        guard var project = projects.first(where: { $0.id == id }), let fromID = project.parentID else {
            throw ProjectStoreError.notFound(id)
        }
        guard areas.contains(where: { $0.id == areaID }) else { throw ProjectStoreError.notFound(areaID) }
        let now = Date.nowForStorage
        project.parentID = areaID
        project.updatedAt = now
        let collapsed = collapsedAreaIDs.subtracting([areaID])

        let record = try BlockRecord(project)
        let (from, to) = try database.dbQueue.write { db in
            let from = try Self.editChildren(of: fromID, in: db, at: now) { $0.removeAll { $0 == id } }
            let to = try Self.editChildren(of: areaID, in: db, at: now) { children in
                children.removeAll { $0 == id }
                children.insert(id, at: min(max(index, 0), children.count))
            }
            try record.update(db)
            try db.setSettingIDs(Self.collapsedAreasKey, areas.map(\.id).filter(collapsed.contains))
            return (from, to)
        }

        replaceArea(from)
        replaceArea(to)
        collapsedAreaIDs = collapsed
        projects = Self.projectsInAreaOrder(projects.map { $0.id == id ? project : $0 }, areas: areas)
    }

    /// `index` counts user areas without the one being moved; Other projects always stays last.
    func moveArea(id: UUID, to index: Int) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaIsFixed }
        guard areas.contains(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
        var order = userAreaIDs.filter { $0 != id }
        order.insert(id, at: min(max(index, 0), order.count))

        try database.dbQueue.write { db in
            try db.setSettingIDs(Self.areaOrderKey, order)
        }

        areas = Self.sidebarOrder(areas, stored: order, defaultAreaID: defaultAreaID)
        projects = Self.projectsInAreaOrder(projects, areas: areas)
    }

    func replaceArea(_ area: Block) {
        guard let index = areas.firstIndex(where: { $0.id == area.id }) else { return }
        areas[index] = area
    }

    /// Stored order first; an area missing from it (written elsewhere) follows in rowid order; Other projects last.
    static func sidebarOrder(_ areas: [Block], stored: [UUID], defaultAreaID: UUID) -> [Block] {
        let userAreas = areas.filter { $0.id != defaultAreaID }
        let byID = Dictionary(uniqueKeysWithValues: userAreas.map { ($0.id, $0) })
        let ordered = stored.compactMap { byID[$0] }
        let rest = userAreas.filter { !stored.contains($0.id) }
        return ordered + rest + areas.filter { $0.id == defaultAreaID }
    }

    static func projectsInAreaOrder(_ projects: [Block], areas: [Block]) -> [Block] {
        let byID = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0) })
        let placed = areas.flatMap { $0.children.compactMap { byID[$0] } }
        let placedIDs = Set(placed.map(\.id))
        return placed + projects.filter { !placedIDs.contains($0.id) }
    }

    private var userAreaIDs: [UUID] {
        areas.map(\.id).filter { $0 != defaultAreaID }
    }
}
