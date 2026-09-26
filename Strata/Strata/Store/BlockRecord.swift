//
//  BlockRecord.swift
//  Strata
//

import Foundation
import GRDB

/// One row of `blocks`, column for column. This is the translation layer
/// `Block` refuses to be: a `Block` is assembled from these columns plus the
/// two JSON blobs, and disassembled back into them, here and nowhere else.
///
/// Nothing in this file decides *which* rows to read or write — that is the
/// store's job. This type only knows how a row and a `Block` correspond.
nonisolated struct BlockRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "blocks"

    var id: String
    var ownerID: String
    var type: String
    var parentID: String?
    var children: String?
    var time: String?
    var content: String?
    var updatedAt: Int64
    var deletedAt: Int64?
    var archivedAt: Int64?

    enum CodingKeys: String, CodingKey {
        case id
        case ownerID = "owner_id"
        case type
        case parentID = "parent_id"
        case children
        case time
        case content
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
        case archivedAt = "archived_at"
    }

    /// Splits a block into its columns. The `time` and `content` blobs are
    /// encoded per kind, so the JSON written is exactly the shape §4 gives
    /// for that type and no other.
    init(_ block: Block) throws {
        let encoder = JSONEncoder()

        id = block.id.uuidString
        ownerID = block.ownerID.uuidString
        type = block.type.rawValue
        parentID = block.parentID?.uuidString
        children = String(decoding: try encoder.encode(block.children.map(\.uuidString)), as: UTF8.self)
        updatedAt = Self.epochMilliseconds(block.updatedAt)
        deletedAt = block.deletedAt.map(Self.epochMilliseconds)
        archivedAt = block.archivedAt.map(Self.epochMilliseconds)

        func json(_ value: some Encodable) throws -> String {
            String(decoding: try encoder.encode(value), as: UTF8.self)
        }

        switch block.kind {
        case let .event(time, content):
            self.time = try json(time)
            self.content = try json(content)
        case let .task(time, content):
            self.time = try json(time)
            self.content = try json(content)
        case let .cloud(time, content):
            self.time = try json(time)
            self.content = try json(content)
        case let .note(content):
            self.time = nil
            self.content = try json(content)
        case let .todo(content):
            self.time = nil
            self.content = try json(content)
        case let .text(content):
            self.time = nil
            self.content = try json(content)
        case let .header2(content):
            self.time = nil
            self.content = try json(content)
        case let .project(content):
            self.time = nil
            self.content = try json(content)
        }
    }

    /// Reassembles the block. Throws on anything the schema cannot rule out
    /// but the model does: a `type` outside the registry (§5), a malformed
    /// UUID, or a blob that is valid JSON but not that type's shape.
    func block() throws -> Block {
        guard let blockType = BlockType(rawValue: type) else {
            throw BlockRecordError.unknownType(type)
        }

        let decoder = JSONDecoder()

        func blob<T: Decodable>(_ column: String?, _ name: String, as _: T.Type) throws -> T {
            guard let column else { throw BlockRecordError.missingBlob(name, type: blockType) }
            return try decoder.decode(T.self, from: Data(column.utf8))
        }

        let kind: BlockKind = switch blockType {
        case .event:
            .event(try blob(time, "time", as: EventTime.self),
                   try blob(content, "content", as: EventContent.self))
        case .task:
            .task(try blob(time, "time", as: TaskTime.self),
                  try blob(content, "content", as: TaskContent.self))
        case .cloud:
            .cloud(try blob(time, "time", as: CloudTime.self),
                   try blob(content, "content", as: CloudContent.self))
        case .note:
            .note(try blob(content, "content", as: NoteContent.self))
        case .todo:
            .todo(try blob(content, "content", as: TodoContent.self))
        case .text:
            .text(try blob(content, "content", as: TextContent.self))
        case .header2:
            .header2(try blob(content, "content", as: Header2Content.self))
        case .project:
            .project(try blob(content, "content", as: ProjectContent.self))
        }

        let childIDs: [UUID] = try children.map { json in
            try decoder.decode([String].self, from: Data(json.utf8)).map(Self.uuid)
        } ?? []

        return Block(
            id: try Self.uuid(id),
            ownerID: try Self.uuid(ownerID),
            parentID: try parentID.map(Self.uuid),
            children: childIDs,
            kind: kind,
            updatedAt: Self.date(updatedAt),
            deletedAt: deletedAt.map(Self.date),
            archivedAt: archivedAt.map(Self.date))
    }

    // MARK: - Column encodings

    private static func uuid(_ string: String) throws -> UUID {
        guard let uuid = UUID(uuidString: string) else {
            throw BlockRecordError.malformedUUID(string)
        }
        return uuid
    }

    /// §5: metadata timestamps are epoch milliseconds.
    static func epochMilliseconds(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    private static func date(_ milliseconds: Int64) -> Date {
        Date(timeIntervalSince1970: Double(milliseconds) / 1000)
    }
}

extension Date {
    /// `Date()` with the precision the `blocks` table keeps (§5). A block
    /// stamped with this reads back from disk equal to itself, so an
    /// in-memory copy and its row never disagree by a fraction of a
    /// millisecond.
    nonisolated static var nowForStorage: Date {
        Date(timeIntervalSince1970: (Date().timeIntervalSince1970 * 1000).rounded() / 1000)
    }
}

nonisolated enum BlockRecordError: Error, Equatable {
    case unknownType(String)
    case malformedUUID(String)
    case missingBlob(String, type: BlockType)
}
