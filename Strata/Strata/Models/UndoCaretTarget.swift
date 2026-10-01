//
//  UndoCaretTarget.swift
//  Strata
//

import Foundation

/// Where the caret goes after an undo or redo changed a page.
nonisolated enum UndoCaretTarget {
    /// The block to put the caret in, given what the undo put back and the
    /// page's blocks before and after it, or `nil` to leave the caret be.
    ///
    /// The last block with words among those put back, in page order: that
    /// is where the edit just reversed was made. When nothing was put back
    /// — the edit added a block, and undoing it removed that block — the
    /// nearest block with words above the first one that vanished, which is
    /// where the caret would have been had the block never been added.
    static func choose(restored: [UUID], before: [Block], after: [Block]) -> UUID? {
        let putBack = Set(restored)
        if let block = after.last(where: { putBack.contains($0.id) && $0.words != nil }) {
            return block.id
        }

        let remaining = Set(after.map(\.id))
        guard let vanished = before.firstIndex(where: { !remaining.contains($0.id) }) else {
            return nil
        }
        return before[..<vanished].last { remaining.contains($0.id) && $0.words != nil }?.id
    }
}
