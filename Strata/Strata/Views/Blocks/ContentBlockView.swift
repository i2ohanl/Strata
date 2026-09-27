//
//  ContentBlockView.swift
//  Strata
//

import SwiftUI

/// One content block, drawn by type. This view picks which one, and builds
/// the editable field the three worded types share — each type's own view
/// only styles it and adds what's particular to it, like a todo's box.
struct ContentBlockView: View {
    let block: Block
    var actions: BlockEditActions
    var focus: BlockFocus
    /// Return in this block's field, with the words either side of the caret.
    var onReturn: (_ head: String, _ tail: String) -> Void
    /// An arrow key taking the caret out of this block's field.
    var onExit: (CaretExit) -> Bool
    /// Backspace at the very start of this block's field, with its words.
    var onBackspaceAtStart: (_ text: String) -> Bool
    /// A slash-menu choice in this block, with its words minus the "/…".
    var onSlashCommand: (SlashCommand, _ remaining: String) -> Void

    var body: some View {
        switch block.kind {
        case let .header2(content):
            Header2BlockView { field(content.text) }
        case let .text(content):
            TextBlockView { field(content.text) }
        case let .note(content):
            NoteBlockView(content: content)
        case let .todo(content):
            TodoBlockView(content: content, onToggle: { actions.toggleTodo(block) }) {
                field(content.text, isStruckThrough: content.done)
            }
        case .event, .task, .cloud, .project:
            // Not content blocks; nothing that lists content passes them in.
            EmptyView()
        }
    }

    private func field(_ text: String, isStruckThrough: Bool = false) -> BlockTextField {
        BlockTextField(
            id: block.id,
            text: text,
            isStruckThrough: isStruckThrough,
            focus: focus,
            onSave: { actions.setText(block, $0) },
            onReturn: onReturn,
            onExit: onExit,
            onBackspaceAtStart: onBackspaceAtStart,
            onSlashCommand: onSlashCommand)
    }
}
