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

    func replaceArea(_ area: Block) {
        guard let index = areas.firstIndex(where: { $0.id == area.id }) else { return }
        areas[index] = area
    }

    /// Every area is followed by its sub-areas. The top level is in stored order, with Other projects last;
    /// an area its stored order or its parent's `children` misses (written elsewhere) follows in rowid order.
    static func sidebarOrder(_ areas: [Block], stored: [UUID], defaultAreaID: UUID) -> [Block] {
        let siblings = Dictionary(grouping: areas.filter { $0.id != defaultAreaID }, by: \.parentID)

        func branches(under parentID: UUID?, order: [UUID]) -> [Block] {
            let unordered = siblings[parentID] ?? []
            let byID = Dictionary(uniqueKeysWithValues: unordered.map { ($0.id, $0) })
            let ordered = order.compactMap { byID[$0] } + unordered.filter { !order.contains($0.id) }
            return ordered.flatMap { [$0] + branches(under: $0.id, order: $0.children) }
        }
        return branches(under: nil, order: stored) + areas.filter { $0.id == defaultAreaID }
    }

    /// An area's sub-areas come before its own projects. `areas` is already in sidebar order.
    static func projectsInAreaOrder(_ projects: [Block], areas: [Block]) -> [Block] {
        let byID = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0) })
        let siblings = Dictionary(grouping: areas, by: \.parentID)

        func placed(under parentID: UUID?) -> [Block] {
            (siblings[parentID] ?? []).flatMap { area in
                placed(under: area.id) + area.children.compactMap { byID[$0] }
            }
        }
        let placed = placed(under: nil)
        let placedIDs = Set(placed.map(\.id))
        return placed + projects.filter { !placedIDs.contains($0.id) }
    }

    private func sortForSidebar(topLevel: [UUID]) {
        areas = Self.sidebarOrder(areas, stored: topLevel, defaultAreaID: defaultAreaID)
        projects = Self.projectsInAreaOrder(projects, areas: areas)
    }

    // MARK: - Nesting

    /// Writes the area's `children` back as its sub-areas, then its projects.
    private func editMembers(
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

    private func checkCanHoldAreas(_ id: UUID) throws {
        guard id != defaultAreaID else { throw ProjectStoreError.defaultAreaHoldsOnlyProjects }
        guard areas.contains(where: { $0.id == id }) else { throw ProjectStoreError.notFound(id) }
    }

    private func areaAndAncestorIDs(of id: UUID) -> Set<UUID> {
        var ids: Set<UUID> = []
        var next: UUID? = id
        while let current = next, ids.insert(current).inserted {
            next = areas.first { $0.id == current }?.parentID
        }
        return ids
    }

    private func storeOpened(_ ids: Set<UUID>, _ db: Database) throws {
        guard !collapsedAreaIDs.isDisjoint(with: ids) else { return }
        let collapsed = collapsedAreaIDs.subtracting(ids)
        try db.setSettingIDs(Self.collapsedAreasKey, areas.map(\.id).filter(collapsed.contains))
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

    /// Inserts a new area at the end of the user's, or opens a collapsed one, and those around it,
    /// so the project shows where it landed.
    func prepare(_ target: AreaTarget, _ db: Database) throws {
        if let newArea = target.newArea {
            try BlockRecord(newArea).insert(db)
            try db.setSettingIDs(Self.areaOrderKey, topLevelAreaIDs + [target.id])
        } else {
            try storeOpened(areaAndAncestorIDs(of: target.id), db)
        }
    }

    func adopt(_ target: AreaTarget) {
        if let newArea = target.newArea { areas.insert(newArea, at: max(areas.count - 1, 0)) }
        collapsedAreaIDs.subtract(areaAndAncestorIDs(of: target.id))
    }

    /// The user's, so without Other projects.
    private var topLevelAreaIDs: [UUID] {
        areas.filter { $0.parentID == nil && $0.id != defaultAreaID }.map(\.id)
    }
}
