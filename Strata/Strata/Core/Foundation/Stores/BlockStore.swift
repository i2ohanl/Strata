//
//  BlockStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

/// A write that rewrites a parent's row is announced through `onParentWritten`,
/// so a store holding its own copy of that parent can stay current.
@Observable
final class BlockStore {
    let database: AppDatabase

    let journal = UndoJournal()

    @ObservationIgnored var onParentWritten: ((Block) -> Void)?

    private let ownerID: UUID

    init(database: AppDatabase) throws {
        self.database = database
        self.ownerID = try database.ownerID()
    }

    // MARK: - Reading

    func contentChildren(of parent: Block) throws -> [Block] {
        try orderedChildren(of: parent).filter { $0.type.isContentBlock }
    }

    func calendarChildren(of parent: Block) throws -> [Block] {
        try orderedChildren(of: parent, ofTypes: [.event, .task, .cloud])
    }

    // MARK: - Arranging

    /// Positions are sibling ids, not indexes: a view shows only some of the children, so an index would land wrong.
    @discardableResult
    func moveChild(_ id: UUID, before beforeID: UUID?, inParent parentID: UUID) throws -> Block {
        let (parent, entry) = try database.dbQueue.write { db -> (Block, UndoEntry?) in
            var capture = UndoCapture()
            try capture.watchChildren(of: parentID, db)

            var parent = try Self.fetchExisting(parentID, db)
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
            return (parent, try capture.makeEntry(db))
        }

        recordInJournal(entry)
        onParentWritten?(parent)
        return parent
    }

    @discardableResult
    func insertChild(_ payload: BlockPayload, inParent parentID: UUID, after afterID: UUID?) throws -> (child: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            if case let .cloud(time, _) = payload {
                try Self.checkNoCloudOverlap(time, db)
            }
            var capture = UndoCapture()
            try capture.watchChildren(of: parentID, db)
            let result = try insertRow(payload, inParent: parentID, after: afterID, db)
            capture.markCreated(result.child.id)
            return (result, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        onParentWritten?(result.parent)
        return result
    }

    /// A header splits into a header and a `text`; a new todo always starts unchecked.
    @discardableResult
    func split(_ id: UUID, head: String, tail: String) throws -> (new: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            let block = try Self.fetchExisting(id, db)
            guard let parentID = block.parentID else {
                throw BlockStoreError.hasNoParent(id)
            }
            var capture = UndoCapture()
            try capture.watch(id, db)
            try capture.watchChildren(of: parentID, db)

            try Self.rewriteText(block, text: head, db)
            let newType: BlockType = block.type == .header2 ? .text : block.type
            let result = try insertRow(Self.wordedPayload(newType, text: tail), inParent: parentID, after: id, db)
            capture.markCreated(result.child.id)
            return (result, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        onParentWritten?(result.parent)
        return (result.child, result.parent)
    }

    @discardableResult
    func merge(_ id: UUID, typedText: String, into targetID: UUID) throws -> (target: Block, parent: Block) {
        let (result, entry) = try database.dbQueue.write { db in
            let target = try Self.fetchExisting(targetID, db)
            guard let targetText = target.editableText else {
                throw BlockStoreError.hasNoText(targetID)
            }
            var capture = UndoCapture()
            try capture.watch(targetID, db)

            let merged = try Self.rewriteText(target, text: targetText + typedText, db)
            let parent = try Self.hardDelete(id, db, &capture)
            return ((merged, parent), try capture.makeEntry(db))
        }
        recordInJournal(entry)
        onParentWritten?(result.1)
        return result
    }

    @discardableResult
    func deleteChild(_ id: UUID) throws -> Block {
        let (parent, entry) = try database.dbQueue.write { db in
            var capture = UndoCapture()
            let parent = try Self.hardDelete(id, db, &capture)
            return (parent, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        onParentWritten?(parent)
        return parent
    }

    // MARK: - Editing

    /// A cloud's own old span doesn't count in the overlap check.
    @discardableResult
    func updateCalendarItem(id: UUID, to payload: BlockPayload) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var block = try Self.fetchExisting(id, db)
            var payload = payload
            switch (block.payload, payload) {
            case let (.task(_, old), .task(time, new)):
                var new = new
                new.done = old.done
                payload = .task(time, new)
            case (.event, .event), (.cloud, .cloud):
                break
            default:
                throw BlockStoreError.notACalendarItem(id)
            }
            if case let .cloud(time, _) = payload {
                try Self.checkNoCloudOverlap(time, excluding: id, db)
            }
            var capture = UndoCapture()
            try capture.watch(id, db)
            block.payload = payload
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        return block
    }

    /// Only this row changes: `updated_at` is per row, so the parent isn't stamped with a change it didn't have.
    @discardableResult
    func setDone(id: UUID, done: Bool) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var block = try Self.fetchExisting(id, db)
            var capture = UndoCapture()
            try capture.watch(id, db)
            switch block.payload {
            case var .todo(content):
                content.done = done
                block.payload = .todo(content)
            case .task(let time, var content):
                content.done = done
                block.payload = .task(time, content)
            default:
                throw BlockStoreError.hasNoDoneState(id)
            }
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        return block
    }

    /// Stored untrimmed: the text is mid-edit, and a trailing space is where the next word goes.
    @discardableResult
    func setText(id: UUID, text: String) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db in
            var capture = UndoCapture()
            try capture.watch(id, db)
            let block = try Self.rewriteText(try Self.fetchExisting(id, db), text: text, db)
            return (block, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        return block
    }

    @discardableResult
    func changeType(id: UUID, to type: BlockType) throws -> Block {
        let (block, entry) = try database.dbQueue.write { db -> (Block, UndoEntry?) in
            var block = try Self.fetchExisting(id, db)
            guard let text = block.editableText else {
                throw BlockStoreError.hasNoText(id)
            }
            if block.type == type { return (block, nil) }
            var capture = UndoCapture()
            try capture.watch(id, db)
            block.payload = try Self.wordedPayload(type, text: text)
            block.updatedAt = .nowForStorage

            try BlockRecord(block).update(db)
            return (block, try capture.makeEntry(db))
        }
        recordInJournal(entry)
        return block
    }

    // MARK: - Pieces

    /// Laid out by `children`, the source of truth for order; an id with no live row behind it is skipped.
    /// `archived_at IS NULL` on the child completes the archive walk: a parent on screen is not archived.
    private func orderedChildren(of parent: Block, ofTypes types: [BlockType]? = nil) throws -> [Block] {
        let typeClause = types.map { "\n  AND type IN (\(databaseQuestionMarks(count: $0.count)))" } ?? ""
        let rows = try database.dbQueue.read { db in
            try BlockRecord
                .fetchAll(db, sql: """
                    SELECT * FROM blocks
                    WHERE parent_id = ? AND archived_at IS NULL\(typeClause)
                    """, arguments: StatementArguments([parent.id.uuidString] + (types ?? []).map(\.rawValue)))
                .map { try $0.block() }
        }
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        return parent.children.compactMap { byID[$0] }
    }

    /// Loads every unarchived cloud and compares in code; no index is needed at this scale.
    private static func checkNoCloudOverlap(_ time: CloudTime, excluding id: UUID? = nil,
                                            _ db: Database) throws {
        let clouds = try BlockRecord
            .fetchAll(db, sql: "SELECT * FROM blocks WHERE type = ? AND archived_at IS NULL",
                      arguments: [BlockType.cloud.rawValue])
            .map { try $0.block() }

        for cloud in clouds where cloud.id != id {
            if case let .cloud(other, content) = cloud.payload, time.overlaps(other) {
                throw BlockStoreError.cloudOverlaps(cloud.id, title: content.title)
            }
        }
    }

    private func insertRow(_ payload: BlockPayload, inParent parentID: UUID, after afterID: UUID?,
                           _ db: Database) throws -> (child: Block, parent: Block) {
        var parent = try Self.fetchExisting(parentID, db)
        let child = Block(ownerID: ownerID, parentID: parentID, payload: payload, updatedAt: .nowForStorage)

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

    private static func hardDelete(_ id: UUID, _ db: Database, _ capture: inout UndoCapture) throws -> Block {
        let block = try fetchExisting(id, db)
        guard let parentID = block.parentID else {
            throw BlockStoreError.hasNoParent(id)
        }
        var parent = try fetchExisting(parentID, db)
        parent.children.removeAll { $0 == id }
        parent.updatedAt = .nowForStorage

        try capture.watchChildren(of: parentID, db)
        try capture.watchSubtree(rootedAt: id, db)
        try db.deleteSubtree(rootedAt: id)
        try BlockRecord(parent).update(db)
        return parent
    }

    private func recordInJournal(_ entry: UndoEntry?) {
        if let entry { journal.record(entry) }
    }

    private static func fetchExisting(_ id: UUID, _ db: Database) throws -> Block {
        guard let record = try BlockRecord.fetchOne(db, key: id.uuidString) else {
            throw BlockStoreError.notFound(id)
        }
        return try record.block()
    }

    private static func wordedPayload(_ type: BlockType, text: String) throws -> BlockPayload {
        switch type {
        case .text: .text(TextContent(text: text))
        case .header2: .header2(Header2Content(text: text))
        case .todo: .todo(TodoContent(text: text))
        default: throw BlockStoreError.typeHasNoText(type)
        }
    }

    @discardableResult
    private static func rewriteText(_ block: Block, text: String, _ db: Database) throws -> Block {
        var block = block
        switch block.payload {
        case var .text(content):
            content.text = text
            block.payload = .text(content)
        case var .header2(content):
            content.text = text
            block.payload = .header2(content)
        case var .todo(content):
            content.text = text
            block.payload = .todo(content)
        default:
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
    case cloudOverlaps(UUID, title: String)
    case notACalendarItem(UUID)

    var errorDescription: String? {
        switch self {
        case let .cloudOverlaps(_, title): "Overlaps the cloud \"\(title)\"."
        case .notFound: "This item no longer exists. It may have been deleted elsewhere."
        default: "Something went wrong saving this change."
        }
    }
}
