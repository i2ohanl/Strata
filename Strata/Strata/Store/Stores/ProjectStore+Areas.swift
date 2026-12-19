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
        guard title.trimmedOrNil != nil else { return nil }
        let target = try resolveArea(.new(title))
        try database.dbQueue.write { db in try prepare(target, db) }
        adopt(target)
        return target.newArea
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

    /// Goes last in the chosen area. Choosing the area it is already in changes nothing.
    func moveProject(id: UUID, to choice: AreaChoice) throws {
        let target = try resolveArea(choice)
        guard projects.first(where: { $0.id == id })?.parentID != target.id else { return }
        try moveProject(id: id, to: target, at: .max)
    }

    /// `index` counts the target area's projects without the one being moved. Opens the target if collapsed.
    func moveProject(id: UUID, toArea areaID: UUID, at index: Int) throws {
        try moveProject(id: id, to: try resolveArea(.existing(areaID)), at: index)
    }

    private func moveProject(id: UUID, to target: AreaTarget, at index: Int) throws {
        let areaID = target.id
        guard var project = projects.first(where: { $0.id == id }), let fromID = project.parentID else {
            throw ProjectStoreError.notFound(id)
        }
        let now = Date.nowForStorage
        project.parentID = areaID
        project.updatedAt = now

        let record = try BlockRecord(project)
        let (from, to) = try database.dbQueue.write { db in
            try prepare(target, db)
            let from = try Self.editChildren(of: fromID, in: db, at: now) { $0.removeAll { $0 == id } }
            let to = try Self.editChildren(of: areaID, in: db, at: now) { children in
                children.removeAll { $0 == id }
                children.insert(id, at: min(max(index, 0), children.count))
            }
            try record.update(db)
            return (from, to)
        }

        adopt(target)
        replaceArea(from)
        replaceArea(to)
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

    // MARK: - The area a project is going into

    /// `prepare` writes what the area needs inside the caller's transaction; `adopt` follows once it has committed.
    struct AreaTarget {
        let id: UUID
        var newArea: Block?
    }

    /// A blank new name is refused; the menus never offer one.
    func resolveArea(_ choice: AreaChoice) throws -> AreaTarget {
        switch choice {
        case let .existing(id):
            return AreaTarget(id: id)
        case let .new(title):
            guard let title = title.trimmedOrNil else { throw ProjectStoreError.areaNeedsName }
            let area = Block(ownerID: ownerID, payload: .area(AreaContent(title: title)), updatedAt: .nowForStorage)
            return AreaTarget(id: area.id, newArea: area)
        }
    }

    /// Inserts a new area at the end of the user's, or opens a collapsed one so the project shows where it landed.
    func prepare(_ target: AreaTarget, _ db: Database) throws {
        if let newArea = target.newArea {
            try BlockRecord(newArea).insert(db)
            try db.setSettingIDs(Self.areaOrderKey, userAreaIDs + [target.id])
        } else if collapsedAreaIDs.contains(target.id) {
            try db.setSettingIDs(Self.collapsedAreasKey, areas.map(\.id).filter {
                $0 != target.id && collapsedAreaIDs.contains($0)
            })
        }
    }

    func adopt(_ target: AreaTarget) {
        if let newArea = target.newArea { areas.insert(newArea, at: max(areas.count - 1, 0)) }
        collapsedAreaIDs.remove(target.id)
    }

    private var userAreaIDs: [UUID] {
        areas.map(\.id).filter { $0 != defaultAreaID }
    }
}
