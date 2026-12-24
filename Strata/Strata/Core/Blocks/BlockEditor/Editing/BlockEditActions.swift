//
//  BlockEditActions.swift
//  Strata
//

import Foundation

/// Actions that create a block return its id so the list can place the caret;
/// `nil` means the write failed and the owner has reported it.
struct BlockEditActions {
    var toggleTodo: (Block) -> Void
    var setText: (Block, String) -> Void
    var move: (_ id: UUID, _ before: UUID?) -> Void
    var split: (_ block: Block, _ head: String, _ tail: String) -> UUID?
    var changeType: (Block, BlockType) -> Void
    var insert: (_ payload: BlockPayload, _ after: UUID?) -> UUID?
    var merge: (_ block: Block, _ text: String, _ into: Block) -> Bool
    var delete: (Block) -> Bool

    /// For previews and the drag's floating copy, which is a picture of a block.
    static let none = BlockEditActions(
        toggleTodo: { _ in }, setText: { _, _ in }, move: { _, _ in },
        split: { _, _, _ in nil }, changeType: { _, _ in }, insert: { _, _ in nil },
        merge: { _, _, _ in false }, delete: { _ in false })
}
