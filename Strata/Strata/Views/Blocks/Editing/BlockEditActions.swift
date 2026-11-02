//
//  BlockEditActions.swift
//  Strata
//

import Foundation

/// Every change a block list can ask its owner to make, in one value, so
/// adding an edit is one new field here rather than another callback
/// threaded through each view on the way down.
///
/// The list never writes anything itself: the owner — a project page now,
/// a note page later — performs the change and shows what was stored.
/// Actions that create a block return its id, so the list can put the
/// caret in it; `nil` means the write failed and the owner has said so.
struct BlockEditActions {
    /// Flip a todo's box.
    var toggleTodo: (Block) -> Void
    /// Replace the words of a `text`, `header_2` or `todo`.
    var setText: (Block, String) -> Void
    /// Put a block just before another sibling, or at the end for `nil`.
    var move: (_ id: UUID, _ before: UUID?) -> Void
    /// Keep `head` in the block, and put `tail` in a new block of the same
    /// type directly after it.
    var split: (_ block: Block, _ head: String, _ tail: String) -> UUID?
    /// Make a worded block another worded type, keeping its words.
    var changeType: (Block, BlockType) -> Void
    /// Add a block just after a sibling, or at the end for `nil`.
    var insert: (_ payload: BlockPayload, _ after: UUID?) -> UUID?
    /// Put `text` — the first block's words, as typed — onto the end of the
    /// second block, and delete the first.
    var merge: (_ block: Block, _ text: String, _ into: Block) -> Bool
    /// Delete a block and everything in it.
    var delete: (Block) -> Bool

    /// Does nothing — for previews, and for the drag's floating copy, which
    /// is a picture of a block rather than the block.
    static let none = BlockEditActions(
        toggleTodo: { _ in }, setText: { _, _ in }, move: { _, _ in },
        split: { _, _, _ in nil }, changeType: { _, _ in }, insert: { _, _ in nil },
        merge: { _, _, _ in false }, delete: { _ in false })
}
