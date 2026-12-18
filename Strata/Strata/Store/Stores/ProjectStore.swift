//
//  ProjectStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// Sidebar order is still `ORDER BY rowid`, across every area.
@Observable
final class ProjectStore {
    let database: AppDatabase

    private(set) var projects: [Block] = []

    private(set) var hiddenCalendarProjectIDs: Set<UUID> = []

    /// The project an item was last created in, anywhere in the app.
    private(set) var lastUsedProjectID: UUID?

    let blocks: BlockStore

    private let ownerID: UUID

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
        projects = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE type = ?
                      AND archived_at IS NULL
                    ORDER BY rowid
                    """, arguments: [BlockType.project.rawValue])
                .map { try $0.block() }
        }
        hiddenCalendarProjectIDs = try database.dbQueue.read { db in
            let stored = try String.fetchOne(
                db, sql: "SELECT value FROM settings WHERE key = ?", arguments: [Self.hiddenCalendarProjectsKey])
            let ids = try stored.map { try JSONDecoder().decode([UUID].self, from: Data($0.utf8)) } ?? []
            return Set(ids)
        }
        lastUsedProjectID = try database.dbQueue.read { db in
            try String.fetchOne(
                db, sql: "SELECT value FROM settings WHERE key = ?", arguments: [Self.lastUsedProjectKey])
                .flatMap(UUID.init(uuidString:))
        }
    }

    func setLastUsedProject(_ id: UUID) throws {
        try database.dbQueue.write { db in
            try db.execute(
                sql: "INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)",
                arguments: [Self.lastUsedProjectKey, id.uuidString])
        }
        lastUsedProjectID = id
    }

    /// The last-used project even when unticked on the calendar; once it is deleted, the first ticked one.
    var newItemProject: Block? {
        projects.first { $0.id == lastUsedProjectID }
            ?? projects.first { !hiddenCalendarProjectIDs.contains($0.id) }
            ?? projects.first
    }

    /// Only ids of current projects are written, so a deleted project's id drops out here.
    func setShownOnCalendar(_ shown: Bool, projectID: UUID) throws {
        var hidden = hiddenCalendarProjectIDs
        if shown { hidden.remove(projectID) } else { hidden.insert(projectID) }
        let kept = projects.map(\.id).filter(hidden.contains)

        let json = String(decoding: try JSONEncoder().encode(kept), as: UTF8.self)
        try database.dbQueue.write { db in
            try db.execute(
                sql: "INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)",
                arguments: [Self.hiddenCalendarProjectsKey, json])
        }
        hiddenCalendarProjectIDs = Set(kept)
    }

    func calendarBlocksAcrossProjects() throws -> [Block] {
        try projects.flatMap { try blocks.calendarChildren(of: $0) }
    }

    /// A blank description is stored as `nil` (absent), as unset fields are elsewhere (§4).
    @discardableResult
    func createProject(title: String, color: ColorPalette, description: String) throws -> Block {
        let project = Block(
            ownerID: ownerID,
            parentID: defaultAreaID,
            payload: .project(Self.projectContent(title: title, color: color, description: description)),
            updatedAt: .nowForStorage)

        let record = try BlockRecord(project)
        try database.dbQueue.write { db in
            try record.insert(db)
            try Self.editChildren(of: defaultAreaID, in: db, at: project.updatedAt) { $0.append(project.id) }
        }

        projects.append(project)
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
        try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
            try Self.editChildren(of: areaID, in: db, at: .nowForStorage) { $0.removeAll { $0 == id } }
        }

        // Project-level changes can't be undone, and entries for blocks in this project would have nowhere to go back to.
        blocks.journal.clear()
        projects.removeAll { $0.id == id }
    }

    private static let hiddenCalendarProjectsKey = "calendar_hidden_projects"
    private static let lastUsedProjectKey = "last_used_project"

    /// An area's `children` and its projects' `parent_id` change in the same transaction (§5 invariant 1).
    private static func editChildren(
        of areaID: UUID, in db: Database, at date: Date, _ change: (inout [UUID]) -> Void
    ) throws {
        guard let record = try BlockRecord.fetchOne(db, key: areaID.uuidString) else {
            throw ProjectStoreError.notFound(areaID)
        }
        var area = try record.block()
        change(&area.children)
        area.updatedAt = date
        try BlockRecord(area).update(db)
    }

    private static func projectContent(title: String, color: ColorPalette, description: String) -> ProjectContent {
        ProjectContent(title: title.trimmed, color: color.hex, description: description.trimmedOrNil)
    }
}

nonisolated enum ProjectStoreError: Error, Equatable {
    case notFound(UUID)
}
