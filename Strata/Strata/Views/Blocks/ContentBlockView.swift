//
//  ContentBlockView.swift
//  Strata
//

import SwiftUI

/// One content block, drawn by type. This view only picks which one — each
/// type has its own view, so each can grow its own editing independently.
struct ContentBlockView: View {
    let block: Block
    var onToggleTodo: () -> Void

    var body: some View {
        switch block.kind {
        case let .header2(content):
            Header2BlockView(content: content)
        case let .text(content):
            TextBlockView(content: content)
        case let .note(content):
            NoteBlockView(content: content)
        case let .todo(content):
            TodoBlockView(content: content, onToggle: onToggleTodo)
        case .event, .task, .cloud, .project:
            // Not content blocks; nothing that lists content passes them in.
            EmptyView()
        }
    }
}
