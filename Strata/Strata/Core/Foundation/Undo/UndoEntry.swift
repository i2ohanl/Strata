//
//  UndoEntry.swift
//  Strata
//

import Foundation

/// Rows are kept as stored, so an entry never looks at block type. A parent restores only its `children`,
/// leaving anything else about it, such as a later rename, as it now is.
nonisolated struct UndoEntry: Sendable, Equatable {
    /// `before` is `nil` for a block the edit created, `after` for one it deleted.
    struct Row: Sendable, Equatable {
        let id: UUID
        let before: BlockRecord?
        let after: BlockRecord?
    }

    struct ChildrenChange: Sendable, Equatable {
        let id: UUID
        let before: String?
        let after: String?
    }

    var rows: [Row]
    var childrenChanges: [ChildrenChange]
}
