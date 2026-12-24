//
//  Block.swift
//  Strata
//

import Foundation

/// Not `Codable`: the store layer translates between a block and its columns plus two JSON blobs.
nonisolated struct Block: Hashable, Sendable, Identifiable {
    let id: UUID
    var ownerID: UUID
    var parentID: UUID?

    /// Source of truth for display order (DATABASE_DESIGN.md invariant 1).
    var children: [UUID]

    var payload: BlockPayload
    var updatedAt: Date
    var deletedAt: Date?

    /// Set only on the archived block; descendants are resolved by walking parents.
    var archivedAt: Date?

    var type: BlockType { payload.type }

    init(
        id: UUID = UUID(),
        ownerID: UUID,
        parentID: UUID? = nil,
        children: [UUID] = [],
        payload: BlockPayload,
        updatedAt: Date,
        deletedAt: Date? = nil,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.ownerID = ownerID
        self.parentID = parentID
        self.children = children
        self.payload = payload
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.archivedAt = archivedAt
    }
}
