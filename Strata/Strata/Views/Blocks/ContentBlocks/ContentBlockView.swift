//
//  ContentBlockView.swift
//  Strata
//

import SwiftUI

struct ContentBlockView: View {
    let block: Block
    var actions: BlockEditActions
    var focus: BlockFocus
    var onReturn: (_ head: String, _ tail: String) -> Void
    var onExit: (CaretExit) -> Bool
    var onBackspaceAtStart: (_ text: String) -> Bool
    var onSlashCommand: (SlashCommand, _ remaining: String) -> Void

    var body: some View {
        switch block.payload {
        case let .header2(content):
            Header2BlockView { textField(content.text) }
        case let .text(content):
            TextBlockView { textField(content.text) }
        case let .note(content):
            NoteBlockView(content: content)
        case let .todo(content):
            TodoBlockView(content: content, onToggle: { actions.toggleTodo(block) }) {
                textField(content.text, isStruckThrough: content.done)
            }
        default:
            // Not content blocks; nothing that lists content passes them in.
            EmptyView()
        }
    }

    private func textField(_ text: String, isStruckThrough: Bool = false) -> BlockTextField {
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
