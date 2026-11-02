//
//  UndoCaretTarget.swift
//  Strata
//

import Foundation

/// Where the caret goes after an undo or redo changed a page.
nonisolated enum UndoCaretTarget {
    /// A block to put the caret in, and where in its words.
    struct Target: Equatable {
        let id: UUID
        /// This many characters in; `nil` for the end.
        let offset: Int?
    }

    /// Where to put the caret, given what the undo put back and the page's
    /// blocks before and after it, or `nil` to leave the caret be.
    ///
    /// The last block with words among those put back, in page order: that
    /// is where the edit just reversed was made. When its words were only
    /// rewritten — typing undone or redone — the caret goes to the end of
    /// what changed, where the typing was, not the end of the block. When
    /// nothing was put back — the edit added a block, and undoing it
    /// removed that block — the end of the nearest block with words above
    /// the first one that vanished, which is where the caret would have been
    /// had the block never been added.
    static func choose(restored: [UUID], before: [Block], after: [Block]) -> Target? {
        let putBack = Set(restored)
        if let block = after.last(where: { putBack.contains($0.id) && $0.editableText != nil }) {
            let earlier = before.first { $0.id == block.id }?.editableText
            return Target(id: block.id, offset: endOfChange(from: earlier, to: block.editableText))
        }

        let remaining = Set(after.map(\.id))
        guard let vanished = before.firstIndex(where: { !remaining.contains($0.id) }),
              let above = before[..<vanished].last(where: { remaining.contains($0.id) && $0.editableText != nil })
        else { return nil }
        return Target(id: above.id, offset: nil)
    }

    /// How many characters into `new` the change from `old` ends: all but
    /// the part the two share at the end. `nil` — the end of the words —
    /// when there is no earlier version to compare, or nothing differs.
    ///
    /// For " beta" typed on the end of "alpha", undone, that is 5; for the
    /// X in "abXcd", redone, it is 3 — just after it.
    private static func endOfChange(from old: String?, to new: String?) -> Int? {
        guard let old, let new, old != new else { return nil }
        let oldCharacters = Array(old), newCharacters = Array(new)
        let sharedStart = zip(oldCharacters, newCharacters).prefix { $0 == $1 }.count
        let room = min(oldCharacters.count, newCharacters.count) - sharedStart
        let sharedEnd = zip(oldCharacters.reversed(), newCharacters.reversed())
            .prefix { $0 == $1 }.count
        return newCharacters.count - min(sharedEnd, room)
    }
}
