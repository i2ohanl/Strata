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

    /// The area's own projects and those of every area under it.
    func projectsInBranch(of area: Block) -> [Block] {
        let branch = Set(areas.map(\.id).filter { areaAndAncestorIDs(of: $0).contains(area.id) })
        return projects.filter { $0.parentID.map(branch.contains) ?? false }
    }

    /// Goes last among its siblings, opening the area it is created in. A blank name isn't saved; the caller treats `nil` as cancelled.
    @discardableResult
    func createArea(title: String, in parentID: UUID? = nil) throws -> Block? {
        guard title.trimmedOrNil != nil else { return nil }
        let target = try resolveArea(.new(title))
        guard let parentID, var area = target.newArea else {
            try database.dbQueue.write { db in try prepare(target, db) }
            adopt(target)
            return target.newArea
        }

        try checkCanHoldAreas(parentID)
        area.parentID = parentID
        let record = try BlockRecord(area)
        let opened = areaAndAncestorIDs(of: parentID)
        let parent = try database.dbQueue.write { db in
            try record.insert(db)
            try storeOpened(opened, db)
            return try editMembers(of: parentID, in: db, at: area.updatedAt) { subAreas, _ in subAreas.append(area.id) }
        }

        collapsedAreaIDs.subtract(opened)
        replaceArea(parent)
        areas.append(area)
        sortForSidebar(topLevel: topLevelAreaIDs)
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
        let order = topLevelAreaIDs.filter { $0 != id }
        let collapsed = collapsedAreaIDs.subtracting([id])

        let parent = try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
            try db.setSettingIDs(Self.areaOrderKey, order)
            try db.setSettingIDs(Self.collapsedAreasKey, Array(collapsed))
            return try area.parentID.map { parentID in
                try Self.editChildren(of: parentID, in: db, at: .nowForStorage) { $0.removeAll { $0 == id } }
            }
        }

        if let parent { replaceArea(parent) }
        areas.removeAll { $0.id == id }
        collapsedAreaIDs = collapsed
    }

    func setCollapsed(_ collapsed: Bool, areaID: UUID) throws {
        try setCollapsed(collapsed, areaIDs: [areaID])
    }

    func setCollapsed(_ collapsed: Bool, areaIDs: [UUID]) throws {
        let ids = collapsed ? collapsedAreaIDs.union(areaIDs) : collapsedAreaIDs.subtracting(areaIDs)
        let stored = areas.map(\.id).filter(ids.contains)
        try database.dbQueue.write { db in
            try db.setSettingIDs(Self.collapsedAreasKey, stored)
        }
        collapsedAreaIDs = ids
    }

    func replaceArea(_ area: Block) {
        guard let index = areas.firstIndex(where: { $0.id == area.id }) else { return }
        areas[index] = area
    }

    // MARK: - Nesting

    /// Writes the area's `children` back as its sub-areas, then its projects.
    func editMembers(
        of areaID: UUID, in db: Database, at date: Date,
        _ change: (_ subAreas: inout [UUID], _ projects: inout [UUID]) -> Void
    ) throws -> Block {
        let areaIDs = Set(areas.map(\.id))
        return try Self.editChildren(of: areaID, in: db, at: date) { children in
            var subAreas = children.filter(areaIDs.contains)
            var projects = children.filter { !areaIDs.contains($0) }
            change(&subAreas, &projects)
            children = subAreas + projects
        }
    }

    func checkCanHoldAreas(_ id: UUID) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaHoldsOnlyProjects }
        guard areas.contains(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
    }

    func areaAndAncestorIDs(of id: UUID) -> Set<UUID> {
        var ids: Set<UUID> = []
        var next: UUID? = id
        while let current = next, ids.insert(current).inserted {
            next = areas.first { $0.id == current }?.parentID
        }
        return ids
    }

    func storeOpened(_ ids: Set<UUID>, _ db: Database) throws {
        guard !collapsedAreaIDs.isDisjoint(with: ids) else { return }
        let collapsed = collapsedAreaIDs.subtracting(ids)
        try db.setSettingIDs(Self.collapsedAreasKey, areas.map(\.id).filter(collapsed.contains))
    }
}
