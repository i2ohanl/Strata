//
//  Database+NotificationInputs.swift
//  Strata
//

import Foundation
import GRDB

nonisolated extension Database {
    /// The live events and tasks starting on or after `date`, and the home
    /// zone — what `NotificationPlanner` needs.
    ///
    /// Anything starting earlier can't have a reminder still to come, so it
    /// isn't read. The caller passes a day before today, to leave room for
    /// zones that are ahead of this one.
    ///
    /// A block counts as archived if its own flag is set or any ancestor's is
    /// (§4), so each candidate's chain of parents is walked. Only the few
    /// candidates are walked, not the whole tree. No date index is needed
    /// (§5): the scan is of the table, as every other day query is.
    func notificationInputs(startingFrom date: CalendarDate) throws -> NotificationInputs {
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
        return NotificationInputs(
            blocks: try rows.map { try $0.block() },
            homeZone: zoneName.flatMap(TimeZone.init(identifier:)) ?? .current)
    }
}
