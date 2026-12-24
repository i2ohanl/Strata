//
//  BlockStore+Undo.swift
//  Strata
//

import Foundation
import GRDB

extension BlockStore {
    /// If a parent is missing, nothing is written and the edit stays in the journal.
    @discardableResult
    func undo() throws -> UndoOutcome? {
        guard let entry = journal.nextUndo else { return nil }
        let outcome = try apply(entry, restoring: .before)
        journal.didUndo()
        outcome.rewrittenParents.forEach { onParentWritten?($0) }
        return outcome
    }

    @discardableResult
    func redo() throws -> UndoOutcome? {
        guard let entry = journal.nextRedo else { return nil }
        let outcome = try apply(entry, restoring: .after)
        journal.didRedo()
        outcome.rewrittenParents.forEach { onParentWritten?($0) }
        return outcome
    }

    private enum Side { case before, after }

    /// Restored rows get a fresh `updated_at`: an undo is a new change, so v2's last-write-wins mustn't rank it older.
    /// Foreign keys are checked at commit, so rows can go back in any order.
    private func apply(_ entry: UndoEntry, restoring side: Side) throws -> UndoOutcome {
        try database.dbQueue.write { db in
            try db.execute(sql: "PRAGMA defer_foreign_keys = ON")
            let now = BlockRecord.epochMilliseconds(.nowForStorage)

            var restored: [UUID] = []
            for row in entry.rows {
                if var record = side == .before ? row.before : row.after {
                    record.updatedAt = now
                    try record.save(db)
                    restored.append(row.id)
                } else {
                    try BlockRecord.deleteOne(db, key: row.id.uuidString)
                }
            }

            var parents: [Block] = []
            for parent in entry.childrenChanges {
                guard var record = try BlockRecord.fetchOne(db, key: parent.id.uuidString) else {
                    throw BlockStoreError.notFound(parent.id)
                }
                record.children = side == .before ? parent.before : parent.after
                record.updatedAt = now
                try record.update(db)
                parents.append(try record.block())
            }

            return UndoOutcome(rewrittenParents: parents, restoredIDs: restored)
        }
    }
}
