//
//  ProjectContentPane.swift
//  Strata
//

import SwiftUI

/// The left half of a project page: the project's content blocks — headings,
/// text, notes and todos — read top to bottom in `children` order, scrolling
/// on its own.
///
/// Editing is arriving a piece at a time. So far a todo's box can be
/// checked and blocks can be dragged into a new order; text and headings
/// are still read-only, and a note's tap has nowhere to go until the note
/// page exists.
struct ProjectContentPane: View {
    let blocks: [Block]
    var onToggleTodo: (Block) -> Void
    var onMove: (_ id: UUID, _ before: UUID?) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("PAGE")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
                    .padding(.leading, BlockGutter.width)

                BlockList(blocks: blocks, onToggleTodo: onToggleTodo, onMove: onMove)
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
