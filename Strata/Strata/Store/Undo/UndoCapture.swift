//
//  UndoCapture.swift
//  Strata
//

import Foundation
import GRDB

/// An edit declares the blocks it will touch before writing, so their "before" is read then; `makeEntry` reads each again for the "after".
nonisolated struct UndoCapture {
    private var rows: [(id: UUID, before: BlockRecord?)] = []
    private var parentsWatched: [(id: UUID, before: String?)] = []

    mutating func watch(_ id: UUID, _ db: Database) throws {
        guard !rows.contains(where: { $0.id == id }) else { return }
        rows.append((id, try BlockRecord.fetchOne(db, key: id.uuidString)))
    }

    mutating func watchSubtree(rootedAt id: UUID, _ db: Database) throws {
        for record in try db.subtreeRecords(rootedAt: id) {
            guard let recordID = UUID(uuidString: record.id),
                  !rows.contains(where: { $0.id == recordID }) else { continue }
            rows.append((recordID, record))
        }
    }

    mutating func markCreated(_ id: UUID) {
        rows.append((id, nil))
    }

    mutating func watchChildren(of id: UUID, _ db: Database) throws {
        guard !parentsWatched.contains(where: { $0.id == id }),
              let record = try BlockRecord.fetchOne(db, key: id.uuidString) else { return }
        parentsWatched.append((id, record.children))
    }

    func makeEntry(_ db: Database) throws -> UndoEntry? {
        var changedRows: [UndoEntry.Row] = []
        for (id, before) in rows {
            let after = try BlockRecord.fetchOne(db, key: id.uuidString)
            if before != after {
                changedRows.append(UndoEntry.Row(id: id, before: before, after: after))
            }
        }

        var changedChildren: [UndoEntry.ChildrenChange] = []
        for (id, before) in parentsWatched {
            let after = try BlockRecord.fetchOne(db, key: id.uuidString)?.children
            if before != after {
                changedChildren.append(UndoEntry.ChildrenChange(id: id, before: before, after: after))
            }
        }

        if changedRows.isEmpty && changedChildren.isEmpty { return nil }
        return UndoEntry(rows: changedRows, childrenChanges: changedChildren)
    }
}
