//
//  BlockStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// Reads and writes that work on any block, whatever its type or parent:
/// listing a parent's children, reordering them, adding and splitting
/// blocks, changing their words. Everything being a block (§1) means a
/// project page and a note page share all of this rather than each having
/// their own.
///
/// Apart from the undo journal it holds no state of its own — every read
/// goes to the database, and every write returns what was stored. A write
/// that rewrites a parent's row is also announced through `onParentWritten`,
/// so a store holding its own copy of that parent (the project list does)
/// can keep it current without this store knowing it exists.
///
/// Every write that changes blocks is also noted in `journal`, inside the
/// same transaction's view of the rows, so `undo()` can put them back (see
/// `BlockStore+Undo.swift`).
@Observable
final class BlockStore {
    let database: AppDatabase

    /// The edits made through this store that can be undone and redone.
    let journal = UndoJournal()

    /// Called with a parent's row after a write changed it — its `children`
    /// and `updated_at`.
    @ObservationIgnored var onParentWritten: ((Block) -> Void)?

    private let ownerID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
    }

    // MARK: - Reading

    /// The content blocks directly inside `parent` — `header_2`, `text`,
    /// `note` and `todo` — in its `children` order. Nothing deeper: a
    /// note's own children belong to the note's page.
    ///
    /// Rows come back by `parent_id` and are then laid out by `children`,
    /// which §5 makes the source of truth for order. An id in `children`
    /// with no live row behind it is skipped rather than treated as an
    /// error.
    ///
    /// Archived-ness is the child's own flag plus the ancestor walk (§4).
    /// A parent whose children are being listed is on screen, so it and its
    /// ancestors aren't archived; `archived_at IS NULL` on the child is the
    /// rest of the walk.
    func contentChildren(of parent: Block) throws -> [Block] {
        let rows = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE parent_id = ? AND archived_at IS NULL
                    """, arguments: [parent.id.uuidString])
                .map { try $0.block() }
        }
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        return parent.children
            .compactMap { byID[$0] }
            .filter { $0.type.isContentBlock }
    }

    /// The events, tasks and clouds directly inside `parent`, live and
    /// unarchived by the same rule as `contentChildren`. In `children`
    /// order — though whoever shows them usually sorts by time instead.
    func calendarChildren(of parent: Block) throws -> [Block] {
        let rows = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE parent_id = ? AND archived_at IS NULL
                      AND type IN (?, ?, ?)
                    """, arguments: [parent.id.uuidString, BlockType.event.rawValue,
                                     BlockType.task.rawValue, BlockType.cloud.rawValue])
                .map { try $0.block() }
        }
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        return parent.children.compactMap { byID[$0] }
    }

    // MARK: - Arranging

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
    /// only some of the children — a page hides calendar blocks, deleted
    /// and archived ones — and an index into what's on screen would land in
    /// the wrong place in the full array.
    @discardableResult
    func moveChild(_ id: UUID, before beforeID: UUID?, inParent parentID: UUID) throws -> Block {
        let (parent, entry) = try database.dbQueue.write { db -> (Block, UndoEntry?) in
            var capture = UndoCapture()
            try capture.watchParent(parentID, db)

            var parent = try Self.fetchLive(parentID, db)
            guard let from = parent.children.firstIndex(of: id) else {
                throw BlockStoreError.notAChild(id, parent: parentID)
            }
            if id == beforeID { return (parent, nil) }

            parent.children.remove(at: from)
            if let beforeID {
                guard let to = parent.children.firstIndex(of: beforeID) else {
                    throw BlockStoreError.notAChild(beforeID, parent: parentID)
                }
                parent.children.insert(id, at: to)
            } else {
                parent.children.append(id)
            }
            parent.updatedAt = .nowForStorage

            try BlockRecord(parent).update(db)
            return (parent, try capture.finish(db))
        }

        record(entry)
        onParentWritten?(parent)
        return parent
    }

    /// Adds a new block inside `parentID`, just after `afterID`, or at the
    /// end when that is `nil`. Returns the new block and the parent as
    /// written.
    ///
    /// The row's `parent_id` and the parent's `children` are written in one
    /// transaction (§5 invariant 1).
    ///
    /// A cloud that overlaps another cloud, in any project, is refused with
    /// `cloudOverlaps` and nothing is written (§4).
    @discardableResult
    func insertChild(_ kind: BlockKind, inParent parentID: UUID, after afterID: UUID?) throws -> (child: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            if case let .cloud(time, _) = kind {
                try Self.checkNoCloudOverlap(time, db)
            }
            var capture = UndoCapture()
            try capture.watchParent(parentID, db)
            let result = try insert(kind, inParent: parentID, after: afterID, db)
            capture.created(result.child.id)
            return (result, try capture.finish(db))
        }
        record(entry)
        onParentWritten?(result.parent)
        return result
    }

    /// What Return does in the middle of some words: `id` keeps `head`, and
    /// a new block of the same type, holding `tail`, goes directly after it.
    /// At the end of a line `tail` is empty, and the new block is too.
    ///
    /// A header is the exception: what follows it is a `text`, not another
    /// header.
    ///
    /// A new todo always starts unchecked, whatever the one it came from.
    /// Both rows and the parent's `children` are written in one transaction.
    @discardableResult
    func split(_ id: UUID, head: String, tail: String) throws -> (new: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            let block = try Self.fetchLive(id, db)
            guard let parentID = block.parentID else {
                throw BlockStoreError.hasNoParent(id)
            }
            var capture = UndoCapture()
            try capture.watch(id, db)
            try capture.watchParent(parentID, db)

            try Self.write(block, text: head, db)
            let newType: BlockType = block.type == .header2 ? .text : block.type
            let result = try insert(Self.kind(newType, text: tail), inParent: parentID, after: id, db)
            capture.created(result.child.id)
            return (result, try capture.finish(db))
        }
        record(entry)
        onParentWritten?(result.parent)
        return (result.child, result.parent)
    }

    /// What Backspace at the start of a block does: `id`'s words — `text`,
    /// as typed, which may be newer than what's stored — go onto the end of
    /// `targetID`, and `id` is deleted. Returns the target and the parent as
    /// written.
    ///
    /// All in one transaction: the target's new words, the delete, and
    /// the parent's `children` losing the id (invariant 1).
    @discardableResult
    func merge(_ id: UUID, text: String, into targetID: UUID) throws -> (target: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            let target = try Self.fetchLive(targetID, db)
            guard let targetText = Self.text(of: target) else {
                throw BlockStoreError.hasNoText(targetID)
            }
            var capture = UndoCapture()
            try capture.watch(targetID, db)

            let merged = try Self.write(target, text: targetText + text, db)
            let parent = try Self.hardDelete(id, db, &capture)
            return ((merged, parent), try capture.finish(db))
        }
        record(entry)
        onParentWritten?(result.1)
        return result
    }

    /// Deletes a block and everything inside it for good, and takes it out of
    /// its parent's `children` in the same transaction (§5 invariant 1).
    /// Returns the parent as written.
    @discardableResult
    func deleteChild(_ id: UUID) throws -> Block {
        let (parent, entry) = try database.dbQueue.write { db in
            var capture = UndoCapture()
            let parent = try Self.hardDelete(id, db, &capture)
            return (parent, try capture.finish(db))
        }
        record(entry)
        onParentWritten?(parent)
        return parent
    }

    // MARK: - Editing

    /// Replaces the time and content of an event, task or cloud with `kind`,
    /// which must be the same type, and returns it as written. Its id, place
    /// and parent are kept, so only its own row changes.
    ///
    /// A task keeps whether it is done. A cloud that now overlaps another
    /// cloud, in any project, is refused with `cloudOverlaps` and nothing
    /// is written (§4) — the cloud's own old span doesn't count.
    @discardableResult
    func updateCalendarItem(id: UUID, to kind: BlockKind) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var block = try Self.fetchLive(id, db)
            var kind = kind
            switch (block.kind, kind) {
            case let (.task(_, old), .task(time, new)):
                var new = new
                new.done = old.done
                kind = .task(time, new)
            case (.event, .event), (.cloud, .cloud):
                break
            default:
                throw BlockStoreError.notEditable(id)
            }
            if case let .cloud(time, _) = kind {
                try Self.checkNoCloudOverlap(time, excluding: id, db)
            }
            var capture = UndoCapture()
            try capture.watch(id, db)
            block.kind = kind
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.finish(db))
        }
        record(entry)
        return block
    }

    /// Checks or unchecks a todo or a task — the two types with a done
    /// state — and returns it as written.
    ///
    /// Only the block's own row changes. `updated_at` is per row — it is
    /// what v2's last-write-wins compares — so the parent above it is left
    /// alone rather than stamped with a change it didn't have.
    @discardableResult
    func setDone(id: UUID, done: Bool) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var block = try Self.fetchLive(id, db)
            var capture = UndoCapture()
            try capture.watch(id, db)
            switch block.kind {
            case var .todo(content):
                content.done = done
                block.kind = .todo(content)
            case .task(let time, var content):
                content.done = done
                block.kind = .task(time, content)
            case .event, .cloud, .note, .text, .header2, .project:
                throw BlockStoreError.hasNoDoneState(id)
            }
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.finish(db))
        }
        record(entry)
        return block
    }

    /// Rewrites the words of a `text`, `header_2` or `todo` and returns the
    /// block as written. Everything else in its content — a todo's `done` —
    /// is kept.
    ///
    /// Stored exactly as typed, not trimmed: the text is mid-edit, and a
    /// trailing space is where the next word goes. An empty string is a
    /// real, empty block.
    ///
    /// As with `setTodoDone`, only this block's row and `updated_at` change.
    @discardableResult
    func setText(id: UUID, text: String) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var capture = UndoCapture()
            try capture.watch(id, db)
            let block = try Self.write(try Self.fetchLive(id, db), text: text, db)
            return (block, try capture.finish(db))
        }
        record(entry)
        return block
    }

    /// Turns a `text`, `header_2` or `todo` into another of those three,
    /// keeping its words, id and place. A todo made this way starts
    /// unchecked. Returns the block as written.
    @discardableResult
    func changeType(id: UUID, to type: BlockType) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db -> (Block, UndoEntry?) in
            var block = try Self.fetchLive(id, db)
            guard let text = Self.text(of: block) else {
                throw BlockStoreError.hasNoText(id)
            }
            if block.type == type { return (block, nil) }
            var capture = UndoCapture()
            try capture.watch(id, db)
            block.kind = try Self.kind(type, text: text)
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.finish(db))
        }
        record(entry)
        return block
    }

    // MARK: - Pieces

    /// Loads every unarchived cloud and compares in code — at this scale no
    /// index is needed (§4).
    private static func checkNoCloudOverlap(_ time: CloudTime, excluding id: UUID? = nil,
                                            _ db: Database) throws {
        let clouds = try BlockRecord
            .fetchAll(db, sql: "SELECT * FROM blocks WHERE type = ? AND archived_at IS NULL",
                      arguments: [BlockType.cloud.rawValue])
            .map { try $0.block() }

        for cloud in clouds where cloud.id != id {
            if case let .cloud(other, content) = cloud.kind, time.overlaps(other) {
                throw BlockStoreError.cloudOverlaps(title: content.title)
            }
        }
    }

    private func insert(_ kind: BlockKind, inParent parentID: UUID, after afterID: UUID?,
                        _ db: Database) throws -> (child: Block, parent: Block) {
        var parent = try Self.fetchLive(parentID, db)
        let child = Block(ownerID: ownerID, parentID: parentID, kind: kind, updatedAt: .nowForStorage)

        if let afterID {
            guard let index = parent.children.firstIndex(of: afterID) else {
                throw BlockStoreError.notAChild(afterID, parent: parentID)
            }
            parent.children.insert(child.id, at: index + 1)
        } else {
            parent.children.append(child.id)
        }
        parent.updatedAt = child.updatedAt

        try BlockRecord(child).insert(db)
        try BlockRecord(parent).update(db)
        return (child, parent)
    }

    /// Deletes the block and everything inside it, and removes it from its
    /// parent's `children`, which is rewritten with a fresh `updated_at`.
    /// Returns the parent as written.
    private static func hardDelete(_ id: UUID, _ db: Database, _ capture: inout UndoCapture) throws -> Block {
        let block = try fetchLive(id, db)
        guard let parentID = block.parentID else {
            throw BlockStoreError.hasNoParent(id)
        }
        var parent = try fetchLive(parentID, db)
        parent.children.removeAll { $0 == id }
        parent.updatedAt = .nowForStorage

        try capture.watchParent(parentID, db)
        try capture.watchSubtree(rootedAt: id, db)
        try db.deleteSubtree(rootedAt: id)
        try BlockRecord(parent).update(db)
        return parent
    }

    /// Notes a finished write in the journal — once its transaction has
    /// committed. `nil` is an edit that changed nothing.
    private func record(_ entry: UndoEntry?) {
        if let entry { journal.record(entry) }
    }

    private static func fetchLive(_ id: UUID, _ db: Database) throws -> Block {
        guard let record = try BlockRecord.fetchOne(db, key: id.uuidString) else {
            throw BlockStoreError.notFound(id)
        }
        return try record.block()
    }

    /// The words of a block that has them — `text`, `header_2`, `todo`.
    private static func text(of block: Block) -> String? {
        switch block.kind {
        case let .text(content): content.text
        case let .header2(content): content.text
        case let .todo(content): content.text
        case .event, .task, .cloud, .note, .project: nil
        }
    }

    /// A fresh block of one of the three types with words, holding `text`.
    private static func kind(_ type: BlockType, text: String) throws -> BlockKind {
        switch type {
        case .text: .text(TextContent(text: text))
        case .header2: .header2(Header2Content(text: text))
        case .todo: .todo(TodoContent(text: text))
        case .event, .task, .cloud, .note, .project: throw BlockStoreError.typeHasNoText(type)
        }
    }

    @discardableResult
    private static func write(_ block: Block, text: String, _ db: Database) throws -> Block {
        var block = block
        switch block.kind {
        case var .text(content):
            content.text = text
            block.kind = .text(content)
        case var .header2(content):
            content.text = text
            block.kind = .header2(content)
        case var .todo(content):
            content.text = text
            block.kind = .todo(content)
        case .event, .task, .cloud, .note, .project:
            throw BlockStoreError.hasNoText(block.id)
        }
        block.updatedAt = .nowForStorage

        try BlockRecord(block).update(db)
        return block
    }
}

nonisolated enum BlockStoreError: Error, Equatable, LocalizedError {
    case notFound(UUID)
    case hasNoDoneState(UUID)
    case hasNoText(UUID)
    case typeHasNoText(BlockType)
    case hasNoParent(UUID)
    case notAChild(UUID, parent: UUID)
    case cloudOverlaps(title: String)
    case notEditable(UUID)

    var errorDescription: String? {
        switch self {
        case let .cloudOverlaps(title): "Overlaps the cloud \"\(title)\"."
        default: nil
        }
    }
}
