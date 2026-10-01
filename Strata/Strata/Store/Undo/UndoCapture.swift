//
//  UndoCapture.swift
//  Strata
//

import Foundation
import GRDB

/// Collects what one edit changes, inside the transaction that makes it, and
/// turns that into an `UndoEntry`.
///
/// The edit says which blocks it is about to touch (`watch`, `watchSubtree`,
/// `watchParent`) before it writes — that is when their "before" is read —
/// and which it created (`created`). `finish` then reads each one again for
/// its "after". Nothing here knows what an edit means, only which rows it
/// ended up changing.
nonisolated struct UndoCapture {
    private var rows: [(id: UUID, before: BlockRecord?)] = []
    private var parents: [(id: UUID, before: String?)] = []

    /// A block about to be changed or deleted.
    mutating func watch(_ id: UUID, _ db: Database) throws {
        guard !rows.contains(where: { $0.id == id }) else { return }
        rows.append((id, try BlockRecord.fetchOne(db, key: id.uuidString)))
    }

    /// A block about to be deleted, and everything inside it.
    mutating func watchSubtree(rootedAt id: UUID, _ db: Database) throws {
        for record in try db.subtreeRecords(rootedAt: id) {
            guard let recordID = UUID(uuidString: record.id),
                  !rows.contains(where: { $0.id == recordID }) else { continue }
            rows.append((recordID, record))
        }
    }

    /// A block the edit has just made.
    mutating func created(_ id: UUID) {
        rows.append((id, nil))
    }

    /// A parent about to have children added, removed or reordered.
    mutating func watchParent(_ id: UUID, _ db: Database) throws {
        guard !parents.contains(where: { $0.id == id }),
              let record = try BlockRecord.fetchOne(db, key: id.uuidString) else { return }
        parents.append((id, record.children))
    }

    /// The entry for what changed, or `nil` if the edit turned out to change
    /// nothing.
    func finish(_ db: Database) throws -> UndoEntry? {
        var changedRows: [UndoEntry.Row] = []
        for (id, before) in rows {
            let after = try BlockRecord.fetchOne(db, key: id.uuidString)
            if before != after {
                changedRows.append(UndoEntry.Row(id: id, before: before, after: after))
            }
        }

        var changedParents: [UndoEntry.Parent] = []
        for (id, before) in parents {
            let after = try BlockRecord.fetchOne(db, key: id.uuidString)?.children
            if before != after {
                changedParents.append(UndoEntry.Parent(id: id, before: before, after: after))
            }
        }

        if changedRows.isEmpty && changedParents.isEmpty { return nil }
        return UndoEntry(rows: changedRows, parents: changedParents)
    }
}
