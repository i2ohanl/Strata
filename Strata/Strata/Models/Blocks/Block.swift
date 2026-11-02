//
//  Block.swift
//  Strata
//

import Foundation

/// Everything is a block. Not `Codable`: a block is assembled from table
/// columns plus two JSON blobs, and that translation belongs to the store layer.
nonisolated struct Block: Hashable, Sendable, Identifiable {
    let id: UUID
    var ownerID: UUID
    var parentID: UUID?

    /// Source of truth for display order (§5 invariant 1).
    var children: [UUID]

    var payload: BlockPayload
    var updatedAt: Date
    var deletedAt: Date?

    /// Set only on the block that was archived; descendants are resolved by walking parents.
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
