//
//  Database+ReminderInputs.swift
//  Strata
//

import Foundation
import GRDB

nonisolated extension Database {
    /// Events and tasks starting on or after `date` that aren't archived
    /// themselves or through any ancestor.
    func reminderInputs(startingFrom date: CalendarDate) throws -> ReminderInputs {
        let rows = try BlockRecord.fetchAll(self, sql: """
            WITH RECURSIVE
            candidates(id) AS (
                SELECT id FROM blocks
                WHERE type IN (?, ?)
                  AND deleted_at IS NULL
                  AND COALESCE(json_extract(time, '$.start_date'), json_extract(time, '$.date')) >= ?
            ),
            chain(root, current) AS (
                SELECT id, id FROM candidates
                UNION ALL
                SELECT chain.root, blocks.parent_id
                FROM chain JOIN blocks ON blocks.id = chain.current
                WHERE blocks.parent_id IS NOT NULL
            )
            SELECT * FROM blocks
            WHERE id IN (SELECT id FROM candidates)
              AND id NOT IN (
                  SELECT chain.root FROM chain JOIN blocks ON blocks.id = chain.current
                  WHERE blocks.archived_at IS NOT NULL)
            """, arguments: [BlockType.event.rawValue, BlockType.task.rawValue, date.description])

        let zoneName = try String.fetchOne(self, sql: "SELECT value FROM settings WHERE key = 'home_zone'")
        return ReminderInputs(
            blocks: try rows.map { try $0.block() },
            homeZone: zoneName.flatMap(TimeZone.init(identifier:)) ?? .current)
    }
}
