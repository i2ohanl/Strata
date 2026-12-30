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

private struct Header2BlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
            .font(.title2.weight(.semibold))
    }
}

private struct TextBlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
    }
}

/// The note page isn't built yet, so the tap does nothing.
private struct NoteBlockView: View {
    let content: NoteContent

    @State private var isHovered = false

    var body: some View {
        Button {
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "doc.text")
                    .foregroundStyle(.secondary)
                Text(content.title)
                    .underline(color: .secondary.opacity(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(isHovered ? AnyShapeStyle(.quaternary.opacity(.medium)) : AnyShapeStyle(.clear),
                        in: RoundedRectangle(cornerRadius: 5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -6)
        .onHover { isHovered = $0 }
    }
}

private struct TodoBlockView<Field: View>: View {
    let content: TodoContent
    var onToggle: () -> Void
    @ViewBuilder var field: Field

    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Button(action: onToggle) {
                Image(systemName: content.done ? "checkmark.square.fill" : "square")
                    .foregroundStyle(isHovered ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .accessibilityLabel(content.text)
            .accessibilityValue(content.done ? "Done" : "Not done")

            field
                .foregroundStyle(content.done ? .secondary : .primary)
        }
    }
}
