//
//  ProjectBlocksPane.swift
//  Strata
//

import SwiftUI

/// The left half of a project page: the project's content blocks — headings,
/// text, notes and todos — read top to bottom in `children` order, scrolling
/// on its own.
///
/// Editing is arriving a piece at a time. So far the words of text,
/// headings and todos can be edited in place, Return makes new blocks, a
/// todo's box can be checked, and blocks can be dragged into a new order.
/// A note's tap has nowhere to go until the note page exists.
struct ProjectBlocksPane: View {
    let blocks: [Block]
    var actions: BlockEditActions
    @Binding var caretRequest: CaretRequest?
    /// Changing this takes focus off the block that has it; see `BlockList`.
    var releaseFocusToken = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("PAGE")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
                    .padding(.leading, BlockGutter.width)

                BlockList(blocks: blocks, actions: actions, caretRequest: $caretRequest,
                          releaseFocusToken: releaseFocusToken)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The handle gutter hangs into the leading padding, so text
            // still starts 24pt in, level with the header above.
            .padding(.leading, 24 - BlockGutter.width)
            .padding(.trailing, 24)
            .padding(.vertical, 16)
        }
    }
}
