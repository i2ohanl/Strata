//
//  Block.swift
//  Strata
//

import Foundation

/// Everything is a block (§1). One type for all eight, because `parent_id`
/// must be able to point at any of them.
///
/// Not `Codable`: a block is assembled from table columns plus two JSON blobs,
/// and that translation belongs to the store layer, not here. These types stay
/// ignorant of GRDB and of SQLite.
nonisolated struct Block: Hashable, Sendable, Identifiable {
    let id: UUID
    var ownerID: UUID

    /// Containment. `NULL` means top-level (§4). For a top-level event, task
    /// or cloud this doubles as project membership — a fusion §4 acknowledges
    /// and the later link-table migration untangles.
    var parentID: UUID?

    /// Ordered child ids. §5: this — not `parent_id` — is the source of truth
    /// for display order, and invariant 1 requires the two to be written
    /// together in one transaction.
    var children: [UUID]

    /// The per-type variation: the `time` and `content` blobs, together.
    var kind: BlockKind

    // Metadata timestamps are `Date` — genuine instants, stored as epoch ms
    // (§5). This is exactly the opposite choice from `CalendarDate`, and for
    // the opposite reason: "when did this row change" *is* a point on the
    // timeline, whereas "when is this scheduled" is a wall-clock intention.
    var updatedAt: Date

    /// Soft-delete tombstone; `nil` means live (§5).
    var deletedAt: Date?

    /// §4: set **only** on the block you archive, never written down the tree.
    /// A block counts as archived if this is set or any ancestor's is, resolved
    /// by walking parents at read time.
    var archivedAt: Date?

    var type: BlockType { kind.type }

    init(
        id: UUID = UUID(),
        ownerID: UUID,
        parentID: UUID? = nil,
        children: [UUID] = [],
        kind: BlockKind,
        updatedAt: Date,
        deletedAt: Date? = nil,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.ownerID = ownerID
        self.parentID = parentID
        self.children = children
        self.kind = kind
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.archivedAt = archivedAt
    }
}

/// The eight-type union (§2 — enums with associated values). Each case carries
/// exactly the blobs its type has: calendar types a time and a content,
/// content types and `project` a content alone.
nonisolated enum BlockKind: Hashable, Sendable {
    case event(EventTime, EventContent)
    case task(TaskTime, TaskContent)
    case cloud(CloudTime, CloudContent)
    case note(NoteContent)
    case todo(TodoContent)
    case text(TextContent)
    case header2(Header2Content)
    case project(ProjectContent)

    var type: BlockType {
        switch self {
        case .event: .event
        case .task: .task
        case .cloud: .cloud
        case .note: .note
        case .todo: .todo
        case .text: .text
        case .header2: .header2
        case .project: .project
        }
    }
}
