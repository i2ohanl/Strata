//
//  ProjectStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// Sidebar order is `ORDER BY rowid`: projects are top-level, so no `children` array orders them.
@Observable
final class ProjectStore {
    let database: AppDatabase

    private(set) var projects: [Block] = []

    let blocks: BlockStore

    private let ownerID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
        self.blocks = try BlockStore(database: database)

        // A write under a project rewrites the project's own row, and `projects` holds a copy of it;
        // without this, reopening the project would show its old `children`.
        blocks.onParentWritten = { [weak self] parent in
            guard let self, let index = projects.firstIndex(where: { $0.id == parent.id }) else { return }
            projects[index] = parent
        }
    }

    /// A top-level block has no ancestors, so `archived_at IS NULL` is the whole archive walk.
    func load() throws {
        projects = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE type = ? AND parent_id IS NULL
                      AND archived_at IS NULL
                    ORDER BY rowid
                    """, arguments: [BlockType.project.rawValue])
                .map { try $0.block() }
        }
    }

    func calendarBlocksAcrossProjects() throws -> [Block] {
        try projects.flatMap { try blocks.calendarChildren(of: $0) }
    }

    /// A blank description is stored as `nil` (absent), as unset fields are elsewhere (§4).
    @discardableResult
    func createProject(title: String, color: ColorPalette, description: String) throws -> Block {
        let project = Block(
            ownerID: ownerID,
            payload: .project(Self.projectContent(title: title, color: color, description: description)),
            updatedAt: .nowForStorage)

        let record = try BlockRecord(project)
        try database.dbQueue.write { db in
            try record.insert(db)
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

    /// A project is top-level, so there is no parent `children` to update.
    func deleteProject(id: UUID) throws {
        try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
        }

        // Project-level changes can't be undone, and entries for blocks in this project would have nowhere to go back to.
        blocks.journal.clear()
        projects.removeAll { $0.id == id }
    }

    private static func projectContent(title: String, color: ColorPalette, description: String) -> ProjectContent {
        ProjectContent(title: title.trimmed, color: color.hex, description: description.trimmedOrNil)
    }
}

nonisolated enum ProjectStoreError: Error, Equatable {
    case notFound(UUID)
}
