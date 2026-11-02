//
//  ProjectStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// The app's view of projects: the list, in display order, and the writes
/// the sidebar and project page can make to projects themselves. What's
/// inside a project — its blocks — is `BlockStore`'s, and works the same
/// for any parent.
///
/// Sidebar order is insertion order — `ORDER BY rowid`. Projects are
/// top-level, so no parent's `children` array orders them, and rowid gives
/// "a new project appends at the end" with no second thing to keep in sync.
/// Manual reordering is not a v1 feature; if it becomes one, order moves
/// somewhere explicit then.
@Observable
final class ProjectStore {
    let database: AppDatabase

    /// Live, unarchived projects in sidebar order.
    private(set) var projects: [Block] = []

    /// The block operations, for whatever is inside a project.
    let blocks: BlockStore

    private let ownerID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
        self.blocks = try BlockStore(database: database)

        // Adding or moving a project's children rewrites the project's own
        // row, and `projects` holds a copy of it. Without this, reopening
        // the project would show its old `children` — the old order.
        blocks.onParentWritten = { [weak self] parent in
            guard let self, let index = projects.firstIndex(where: { $0.id == parent.id }) else { return }
            projects[index] = parent
        }
    }

    /// Reads the list from disk. Cheap enough (§5) to call whenever the
    /// sidebar appears rather than caching across launches.
    ///
    /// A top-level block has no ancestors, so §4's "archived if own flag or
    /// any ancestor's" collapses to its own flag here — the `archived_at IS
    /// NULL` filter is the whole ancestor walk for a project.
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

    /// Creates a top-level project and appends it to `projects`.
    ///
    /// `description` is stored as `nil` when blank: "optional" in the dialog
    /// means the key is absent, matching how the `time` blob treats unset
    /// fields (§4).
    @discardableResult
    func createProject(title: String, color: ColorPalette, description: String) throws -> Block {
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        let project = Block(
            ownerID: ownerID,
            payload: .project(ProjectContent(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                color: color.hex,
                description: trimmedDescription.isEmpty ? nil : trimmedDescription)),
            updatedAt: .nowForStorage)

        let record = try BlockRecord(project)
        try database.dbQueue.write { db in
            try record.insert(db)
        }

        projects.append(project)
        return project
    }

    /// Rewrites a project's title, colour and description, with the same
    /// trimming and blank-means-absent rule as `createProject`.
    @discardableResult
    func updateProject(id: UUID, title: String, color: ColorPalette, description: String) throws -> Block {
        guard let index = projects.firstIndex(where: { $0.id == id }) else {
            throw ProjectStoreError.notFound(id)
        }
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        var project = projects[index]
        project.payload = .project(ProjectContent(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            color: color.hex,
            description: trimmedDescription.isEmpty ? nil : trimmedDescription))
        project.updatedAt = .nowForStorage

        let record = try BlockRecord(project)
        try database.dbQueue.write { db in
            try record.update(db)
        }

        projects[index] = project
        return project
    }

    /// Hard-deletes a project and its whole subtree, at any depth, then drops
    /// it from `projects`. The rows are gone, not tombstoned: v1 has nothing
    /// to sync a tombstone to.
    ///
    /// A project is top-level, so there is no parent `children` array to
    /// remove it from (invariant 1 has nothing to do here).
    func deleteProject(id: UUID) throws {
        try database.dbQueue.write { db in
            try db.deleteSubtree(rootedAt: id)
        }

        // Project-level changes can't be undone, and entries for blocks in
        // this project would have nowhere to go back to.
        blocks.journal.clear()
        projects.removeAll { $0.id == id }
    }
}

nonisolated enum ProjectStoreError: Error, Equatable {
    case notFound(UUID)
}
