//
//  Database+Subtree.swift
//  Strata
//

import Foundation
import GRDB

nonisolated extension Database {
    private static let subtreeCTE = """
        WITH RECURSIVE subtree(id) AS (
            SELECT ?
            UNION ALL
            SELECT blocks.id FROM blocks JOIN subtree ON blocks.parent_id = subtree.id
        )
        """

    func subtreeRecords(rootedAt id: UUID) throws -> [BlockRecord] {
        try BlockRecord.fetchAll(self, sql: """
            \(Self.subtreeCTE)
            SELECT * FROM blocks WHERE id IN (SELECT id FROM subtree)
            """, arguments: [id.uuidString])
    }

    /// One statement, so the foreign key is checked once the subtree is gone; also sweeps rows still carrying `deleted_at`.
    /// Callers remove the id from the parent's `children` in the same transaction (DATABASE_DESIGN.md invariant 1).
    @discardableResult
    func deleteSubtree(rootedAt id: UUID) throws -> Int {
        try execute(sql: """
            \(Self.subtreeCTE)
            DELETE FROM blocks WHERE id IN (SELECT id FROM subtree)
            """, arguments: [id.uuidString])
        return changesCount
    }
}
