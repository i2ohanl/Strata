//
//  ProjectStore.swift
//  CalendarApp
//

import Foundation
import GRDB
import Observation

/// The sidebar's view of projects: the list, in display order, and the one
/// write the sidebar can make.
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
}
