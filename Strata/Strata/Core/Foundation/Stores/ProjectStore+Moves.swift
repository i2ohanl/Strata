//
//  ProjectStore+Moves.swift
//  Strata
//

import Foundation
import GRDB

extension ProjectStore {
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
            let to = try editMembers(of: areaID, in: db, at: now) { _, projects in
                projects.insert(id, at: min(max(index, 0), projects.count))
            }
            try record.update(db)
            return (from, to)
        }

        adopt(target)
        replaceArea(from)
        replaceArea(to)
        projects = Self.projectsInAreaOrder(projects.map { $0.id == id ? project : $0 }, areas: areas)
    }

    /// `parentID` is `nil` for the top level, where Other projects always stays last.
    /// `index` counts the new siblings without the area being moved.
    func moveArea(id: UUID, into parentID: UUID?, at index: Int) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaIsFixed }
        guard var area = areas.first(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
        var opened: Set<UUID> = []
        if let parentID {
            try checkCanHoldAreas(parentID)
            opened = areaAndAncestorIDs(of: parentID)
            guard !opened.contains(id) else { throw ProjectStoreError.areaInsideItself }
        }

        let oldParentID = area.parentID
        let now = Date.nowForStorage
        if oldParentID != parentID {
            area.parentID = parentID
            area.updatedAt = now
        }
        var order = topLevelAreaIDs.filter { $0 != id }
        if parentID == nil { order.insert(id, at: min(max(index, 0), order.count)) }

        let record = try BlockRecord(area)
        let parents = try database.dbQueue.write { db in
            var parents: [Block] = []
            if let oldParentID {
                parents.append(try Self.editChildren(of: oldParentID, in: db, at: now) { $0.removeAll { $0 == id } })
            }
            if let parentID {
                parents.append(try editMembers(of: parentID, in: db, at: now) { subAreas, _ in
                    subAreas.insert(id, at: min(max(index, 0), subAreas.count))
                })
            }
            if oldParentID != parentID { try record.update(db) }
            try db.setSettingIDs(Self.areaOrderKey, order)
            try storeOpened(opened, db)
            return parents
        }

        parents.forEach(replaceArea)
        replaceArea(area)
        collapsedAreaIDs.subtract(opened)
        sortForSidebar(topLevel: order)
    }
}
