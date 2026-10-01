//
//  BlockStore+Undo.swift
//  Strata
//

import Foundation
import GRDB

/// Making the database match an entry of the journal, either way round.
extension BlockStore {
    /// Reverses the newest edit in the journal and returns what it touched,
    /// or `nil` when there is nothing to undo.
    ///
    /// All in one transaction. If anything in it can't be done — the parent
    /// an edit's `children` belonged to is gone — nothing is written and the
    /// edit stays in the journal.
    @discardableResult
    func undo() throws -> UndoOutcome? {
        guard let entry = journal.nextUndo else { return nil }
        let outcome = try apply(entry, restoring: .before)
        journal.didUndo()
        outcome.parents.forEach { onParentWritten?($0) }
        return outcome
    }

    /// Repeats the newest undone edit and returns what it touched, or `nil`
    /// when there is nothing to redo.
    @discardableResult
    func redo() throws -> UndoOutcome? {
        guard let entry = journal.nextRedo else { return nil }
        let outcome = try apply(entry, restoring: .after)
        journal.didRedo()
        outcome.parents.forEach { onParentWritten?($0) }
        return outcome
    }

    private enum Side { case before, after }

    /// Puts every row of the entry, and each parent's `children`, into
    /// their `side` shape.
    ///
    /// Restored rows and parents get a fresh `updated_at` rather than the
    /// old one: an undo is a new change, and v2's last-write-wins would
    /// otherwise see it as older than the edit it reverses.
    ///
    /// Foreign keys are checked at commit, not row by row, so rows can go
    /// back in any order — a deleted note's children needn't wait for it.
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
            for parent in entry.parents {
                guard var record = try BlockRecord.fetchOne(db, key: parent.id.uuidString) else {
                    throw BlockStoreError.notFound(parent.id)
                }
                record.children = side == .before ? parent.before : parent.after
                record.updatedAt = now
                try record.update(db)
                parents.append(try record.block())
            }

            return UndoOutcome(parents: parents, restored: restored)
        }
    }
}
