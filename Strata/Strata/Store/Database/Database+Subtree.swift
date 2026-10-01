//
//  Database+Subtree.swift
//  Strata
//

import Foundation
import GRDB

nonisolated extension Database {
    /// Every block under `id` and `id` itself, found by walking `parent_id`
    /// down. Adds the CTE `subtree(id)`.
    private static let subtreeCTE = """
        WITH RECURSIVE subtree(id) AS (
            SELECT ?
            UNION ALL
            SELECT blocks.id FROM blocks JOIN subtree ON blocks.parent_id = subtree.id
        )
        """

    /// The rows of the block `id` and everything inside it, at any depth,
    /// as they are stored. Empty when there is no such block.
    func subtreeRecords(rootedAt id: UUID) throws -> [BlockRecord] {
        try BlockRecord.fetchAll(self, sql: """
            \(Self.subtreeCTE)
            SELECT * FROM blocks WHERE id IN (SELECT id FROM subtree)
            """, arguments: [id.uuidString])
    }

    /// Hard-deletes the block `id` and everything inside it, at any depth,
    /// and returns how many rows went.
    ///
    /// One statement, so the foreign key on `parent_id` is checked once the
    /// whole subtree is gone rather than row by row; no depth-first ordering
    /// is needed (§5 invariant 3). Rows still carrying a `deleted_at` from
    /// before deletes were hard are swept up too, since they would otherwise
    /// block their parent's removal.
    ///
    /// This doesn't touch the parent's `children` — taking the id out of it
    /// is the caller's, in the same transaction (§5 invariant 1).
    @discardableResult
    func deleteSubtree(rootedAt id: UUID) throws -> Int {
        try execute(sql: """
            \(Self.subtreeCTE)
            DELETE FROM blocks WHERE id IN (SELECT id FROM subtree)
            """, arguments: [id.uuidString])
        return changesCount
    }
}
