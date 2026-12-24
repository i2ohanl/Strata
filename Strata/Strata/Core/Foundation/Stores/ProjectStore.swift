//
//  ProjectStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// `projects` is in sidebar order: area by area, sub-areas' projects before the area's own.
@Observable
final class ProjectStore {
    let database: AppDatabase

    internal(set) var projects: [Block] = []

    /// Every area, each followed by its sub-areas; Other projects last.
    internal(set) var areas: [Block] = []

    internal(set) var collapsedAreaIDs: Set<UUID> = []

    private(set) var hiddenCalendarProjectIDs: Set<UUID> = []

    /// The project an item was last created in, anywhere in the app.
    private(set) var lastUsedProjectID: UUID?

    let blocks: BlockStore

    let ownerID: UUID

    let defaultAreaID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
        self.defaultAreaID = try database.defaultAreaID()
        self.blocks = try BlockStore(database: database)

        // A write under a project rewrites the project's own row, and `projects` holds a copy of it;
        // without this, reopening the project would show its old `children`.
        blocks.onParentWritten = { [weak self] parent in
            guard let self, let index = projects.firstIndex(where: { $0.id == parent.id }) else { return }
            projects[index] = parent
        }
    }

    /// Nothing archives an area yet, so the project's own `archived_at` is the whole archive walk.
    func load() throws {
        try database.dbQueue.read { db in
            func fetch(_ type: BlockType) throws -> [Block] {
                try BlockRecord
                    .fetchAll(db, sql: """
                        SELECT * FROM blocks
                        WHERE type = ? AND archived_at IS NULL
                        ORDER BY rowid
                        """, arguments: [type.rawValue])
                    .map { try $0.block() }
            }
            areas = Self.sidebarOrder(
                try fetch(.area), stored: try db.settingIDs(Self.areaOrderKey), defaultAreaID: defaultAreaID)
            projects = Self.projectsInAreaOrder(try fetch(.project), areas: areas)
            collapsedAreaIDs = Set(try db.settingIDs(Self.collapsedAreasKey))
            hiddenCalendarProjectIDs = Set(try db.settingIDs(Self.hiddenCalendarProjectsKey))
            lastUsedProjectID = try db.setting(Self.lastUsedProjectKey).flatMap(UUID.init(uuidString:))
        }
    }

    func setLastUsedProject(_ id: UUID) throws {
        try database.dbQueue.write { db in try db.setSetting(Self.lastUsedProjectKey, id.uuidString) }
        lastUsedProjectID = id
    }

    /// The last-used project even when unticked on the calendar; once it is deleted, the first ticked one.
    var newItemProject: Block? {
        projects.first { $0.id == lastUsedProjectID }
            ?? projects.first { !hiddenCalendarProjectIDs.contains($0.id) }
            ?? projects.first
    }

    func calendarFilterState(of projectIDs: [UUID]) -> CalendarFilterState {
        CalendarFilterState(
            shown: projectIDs.filter { !hiddenCalendarProjectIDs.contains($0) }.count,
            of: projectIDs.count)
    }

    /// Only ids of current projects are written, so a deleted project's id drops out here.
    func setShownOnCalendar(_ shown: Bool, projectIDs: [UUID]) throws {
        var hidden = hiddenCalendarProjectIDs
        if shown { hidden.subtract(projectIDs) } else { hidden.formUnion(projectIDs) }
        let kept = projects.map(\.id).filter(hidden.contains)

        try database.dbQueue.write { db in try db.setSettingIDs(Self.hiddenCalendarProjectsKey, kept) }
        hiddenCalendarProjectIDs = Set(kept)
    }

    func calendarBlocksAcrossProjects() throws -> [Block] {
        try projects.flatMap { try blocks.calendarChildren(of: $0) }
    }

    /// A blank description is stored as `nil` (absent), as unset fields are elsewhere.
    /// With no area chosen it goes into Other projects. A new area is saved in the same transaction.
    @discardableResult
    func createProject(title: String, color: ColorPalette, description: String,
                       in choice: AreaChoice? = nil) throws -> Block {
        let target = try resolveArea(choice ?? .existing(defaultAreaID))
        let project = Block(
            ownerID: ownerID,
            parentID: target.id,
            payload: .project(Self.projectContent(title: title, color: color, description: description)),
            updatedAt: .nowForStorage)

        let record = try BlockRecord(project)
        let area = try database.dbQueue.write { db in
            try prepare(target, db)
            try record.insert(db)
            return try Self.editChildren(of: target.id, in: db, at: project.updatedAt) { $0.append(project.id) }
        }

        adopt(target)
        replaceArea(area)
        projects = Self.projectsInAreaOrder(projects + [project], areas: areas)
        return project
    }

    @discardableResult
    func updateProject(id: UUID, title: String, color: ColorPalette, description: String) throws -> Block {
        guard let index = projects.firstIndex(where: { $0.id == id }) else {
            throw ProjectStoreError.notFound(id)
        }
        var project = projects[index]
        project.payload = .project(Self.projectContent(title: title, color: color, description: description))
        project.updatedAt = .nowForStorage

        let record = try BlockRecord(project)
        try database.dbQueue.write { db in
            try record.update(db)
        }

        projects[index] = project
        return project
    }

    func deleteProject(id: UUID) throws {
        guard let areaID = projects.first(where: { $0.id == id })?.parentID else {
            throw ProjectStoreError.notFound(id)
        }
        let area = try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
            return try Self.editChildren(of: areaID, in: db, at: .nowForStorage) { $0.removeAll { $0 == id } }
        }
        replaceArea(area)

        // Project-level changes can't be undone, and entries for blocks in this project would have nowhere to go back to.
        blocks.journal.clear()
        projects.removeAll { $0.id == id }
    }

    /// An area's `children` and its members' `parent_id` change in the same transaction (DATABASE_DESIGN.md invariant 1).
    static func editChildren(
        of areaID: UUID, in db: Database, at date: Date, _ change: (inout [UUID]) -> Void
    ) throws -> Block {
        guard let record = try BlockRecord.fetchOne(db, key: areaID.uuidString) else {
            throw ProjectStoreError.notFound(areaID)
        }
        var area = try record.block()
        change(&area.children)
        area.updatedAt = date
        try BlockRecord(area).update(db)
        return area
    }

    static let areaOrderKey = "sidebar_area_order"
    static let collapsedAreasKey = "sidebar_collapsed_areas"
    private static let hiddenCalendarProjectsKey = "calendar_hidden_projects"
    private static let lastUsedProjectKey = "last_used_project"

    private static func projectContent(title: String, color: ColorPalette, description: String) -> ProjectContent {
        ProjectContent(title: title.trimmed, color: color.hex, description: description.trimmedOrNil)
    }
}

nonisolated enum ProjectStoreError: LocalizedError, Equatable {
    case notFound(UUID)
    case areaNotEmpty(UUID)
    case areaNeedsName
    case defaultAreaIsFixed
    case defaultAreaHoldsOnlyProjects
    case areaInsideItself

    var errorDescription: String? {
        switch self {
        case .notFound: "This item no longer exists."
        case .areaNotEmpty: "Move everything out of this area before deleting it."
        case .areaNeedsName: "Give the new area a name."
        case .defaultAreaIsFixed: "Other projects can't be renamed or deleted."
        case .defaultAreaHoldsOnlyProjects: "Other projects can't hold areas."
        case .areaInsideItself: "An area can't go inside itself."
        }
    }
}
