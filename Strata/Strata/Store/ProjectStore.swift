//
//  ProjectStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// The app's view of projects: the list, in display order, and the writes
/// the sidebar and project page can make.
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

    private let ownerID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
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
                      AND deleted_at IS NULL AND archived_at IS NULL
                    ORDER BY rowid
                    """, arguments: [BlockType.project.rawValue])
                .map { try $0.block() }
        }
    }

    /// The content blocks directly inside a project — `header_2`, `text`,
    /// `note` and `todo` — in the project's `children` order. Nothing
    /// deeper: a note's own children belong to the note's page.
    ///
    /// Rows come back by `parent_id` and are then laid out by `children`,
    /// which §5 makes the source of truth for order. An id in `children`
    /// with no live row behind it is skipped rather than treated as an
    /// error.
    ///
    /// Archived-ness is the child's own flag plus the ancestor walk (§4).
    /// The only ancestor is the project, and an archived project never
    /// reaches the page, so `archived_at IS NULL` on the child is the
    /// whole walk here.
    func contentBlocks(of project: Block) throws -> [Block] {
        let rows = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE parent_id = ? AND deleted_at IS NULL AND archived_at IS NULL
                    """, arguments: [project.id.uuidString])
                .map { try $0.block() }
        }
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        return project.children
            .compactMap { byID[$0] }
            .filter { $0.type.isContentBlock }
    }

    /// Moves a block to a new place among its siblings: just before
    /// `beforeID`, or to the end when that is `nil`. Returns the parent as
    /// written.
    ///
    /// Only the parent's `children` array changes. The block keeps its
    /// parent, so `parent_id` is already right and invariant 1 has nothing
    /// else to write. The parent's `updated_at` moves because its row did
    /// change.
    ///
    /// Positions are given as sibling ids, not indexes, because a view shows
    /// only some of the children — the page hides calendar blocks, deleted
    /// and archived ones — and an index into what's on screen would land in
    /// the wrong place in the full array.
    ///
    /// Written against any parent, not only projects, so notes can reuse it.
    /// If the parent is a listed project, `projects` is updated to match.
    @discardableResult
    func moveChild(_ id: UUID, before beforeID: UUID?, inParent parentID: UUID) throws -> Block {
        let parent = try database.dbQueue.write { db in
            guard let record = try BlockRecord.fetchOne(db, key: parentID.uuidString),
                  record.deletedAt == nil else {
                throw ProjectStoreError.notFound(parentID)
            }
            var parent = try record.block()
            guard let from = parent.children.firstIndex(of: id) else {
                throw ProjectStoreError.notAChild(id, parent: parentID)
            }
            if id == beforeID { return parent }

            parent.children.remove(at: from)
            if let beforeID {
                guard let to = parent.children.firstIndex(of: beforeID) else {
                    throw ProjectStoreError.notAChild(beforeID, parent: parentID)
                }
                parent.children.insert(id, at: to)
            } else {
                parent.children.append(id)
            }
            parent.updatedAt = .nowForStorage

            try BlockRecord(parent).update(db)
            return parent
        }

        if let index = projects.firstIndex(where: { $0.id == parentID }) {
            projects[index] = parent
        }
        return parent
    }

    /// Checks or unchecks a todo and returns it as written.
    ///
    /// Only the todo's own row changes. `updated_at` is per row — it is what
    /// v2's last-write-wins compares — so the project above it is left
    /// alone rather than stamped with a change it didn't have.
    @discardableResult
    func setTodoDone(id: UUID, done: Bool) throws -> Block {
        try database.dbQueue.write { db in
            guard let record = try BlockRecord.fetchOne(db, key: id.uuidString),
                  record.deletedAt == nil else {
                throw ProjectStoreError.notFound(id)
            }
            var todo = try record.block()
            guard case var .todo(content) = todo.kind else {
                throw ProjectStoreError.notATodo(id)
            }
            content.done = done
            todo.kind = .todo(content)
            todo.updatedAt = .nowForStorage

            try BlockRecord(todo).update(db)
            return todo
        }
    }

    /// Creates a top-level project and appends it to `projects`.
    ///
    /// `description` is stored as `nil` when blank: "optional" in the dialog
    /// means the key is absent, matching how the `time` blob treats unset
    /// fields (§4).
    @discardableResult
    func createProject(title: String, color: ProjectPalette, description: String) throws -> Block {
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        let project = Block(
            ownerID: ownerID,
            kind: .project(ProjectContent(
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
    func updateProject(id: UUID, title: String, color: ProjectPalette, description: String) throws -> Block {
        guard let index = projects.firstIndex(where: { $0.id == id }) else {
            throw ProjectStoreError.notFound(id)
        }
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        var project = projects[index]
        project.kind = .project(ProjectContent(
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

    /// Soft-deletes a project and its whole subtree (§5 invariant 3), then
    /// drops it from `projects`.
    ///
    /// The subtree is found by walking `parent_id` down from the project, so
    /// it reaches everything contained at any depth. Only live rows are
    /// stamped: a descendant already tombstoned keeps its original time.
    /// `updated_at` moves with `deleted_at`, because a tombstone is a change
    /// v2 sync has to see.
    ///
    /// A project is top-level, so there is no parent `children` array to
    /// remove it from (invariant 1 has nothing to do here), and the rows
    /// inside the subtree keep their own `children` and `parent_id` intact.
    func deleteProject(id: UUID) throws {
        let now = BlockRecord.epochMilliseconds(.nowForStorage)
        try database.dbQueue.write { db in
            try db.execute(sql: """
                WITH RECURSIVE subtree(id) AS (
                    SELECT ?
                    UNION ALL
                    SELECT blocks.id FROM blocks JOIN subtree ON blocks.parent_id = subtree.id
                )
                UPDATE blocks SET deleted_at = ?, updated_at = ?
                WHERE id IN (SELECT id FROM subtree) AND deleted_at IS NULL
                """, arguments: [id.uuidString, now, now])
        }

        projects.removeAll { $0.id == id }
    }
}

nonisolated enum ProjectStoreError: Error, Equatable {
    case notFound(UUID)
    case notATodo(UUID)
    case notAChild(UUID, parent: UUID)
}
