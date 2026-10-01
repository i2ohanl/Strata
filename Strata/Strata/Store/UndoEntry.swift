//
//  UndoEntry.swift
//  Strata
//

import Foundation

/// One undoable edit: the rows it changed, as they were before and after.
///
/// Rows are kept exactly as stored, so an entry never looks at what kind of
/// block it holds — a typed word, a ticked box, a moved event and a deleted
/// note are all just rows going back to an earlier shape.
///
/// A parent is not a changed row but a changed list: an edit that adds,
/// removes or reorders children rewrites the parent's `children`, and only
/// that column is restored. Anything else about the parent — a project's
/// title or colour, which no edit here can undo — is left as it now is.
nonisolated struct UndoEntry: Sendable, Equatable {
    /// A block the edit changed. `before` is `nil` for a block the edit
    /// created, `after` is `nil` for one it deleted.
    struct Row: Sendable, Equatable {
        let id: UUID
        let before: BlockRecord?
        let after: BlockRecord?
    }

    /// A parent whose `children` the edit rewrote, as the stored JSON.
    struct Parent: Sendable, Equatable {
        let id: UUID
        let before: String?
        let after: String?
    }

    var rows: [Row]
    var parents: [Parent]
}
