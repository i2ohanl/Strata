//
//  ProjectContentPane.swift
//  Strata
//

import SwiftUI

/// The left half of a project page: the project's content blocks — headings,
/// text, notes and todos — read top to bottom in `children` order, scrolling
/// on its own.
///
/// Read-only for now. Editing in place (a cursor, drag handles) comes next,
/// so nothing here takes a tap except a note, and that has nowhere to go
/// until the note page exists.
struct ProjectContentPane: View {
    let blocks: [Block]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("PAGE")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)

                ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                    ContentBlockRow(block: block)
                        .padding(.top, index == 0 ? 0 : spacing(above: block, after: blocks[index - 1]))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
    }

    /// A run of todos reads as one checklist, so consecutive todos sit
    /// closer together than any other pair of blocks.
    private func spacing(above block: Block, after previous: Block) -> CGFloat {
        block.type == .todo && previous.type == .todo ? 4 : 12
    }
}

/// One content block, drawn by type.
private struct ContentBlockRow: View {
    let block: Block

    var body: some View {
        switch block.kind {
        case let .header2(content):
            Text(content.text)
                .font(.title2.weight(.semibold))
                .textSelection(.enabled)
        case let .text(content):
            Text(content.text)
                .textSelection(.enabled)
        case let .note(content):
            NoteLink(title: content.title)
        case let .todo(content):
            TodoLine(content: content)
        case .event, .task, .cloud, .project:
            // Not content blocks; `contentBlocks(of:)` never returns them.
            EmptyView()
        }
    }
}

/// A note is a page, so it shows as a link to one: document icon, title,
/// chevron. The note page isn't built yet, so the tap does nothing.
private struct NoteLink: View {
    let title: String

    @State private var isHovered = false

    var body: some View {
        Button {
            // Opens the note page once it exists.
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "doc.text")
                    .foregroundStyle(.secondary)
                Text(title)
                    .underline(color: .secondary.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(.quaternary.opacity(isHovered ? 0.6 : 0), in: RoundedRectangle(cornerRadius: 5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -6)
        .onHover { isHovered = $0 }
    }
}

/// A checklist line. A done todo is struck through and dimmed. The box
/// doesn't toggle yet — that arrives with editing.
private struct TodoLine: View {
    let content: TodoContent

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: content.done ? "checkmark.square.fill" : "square")
                .foregroundStyle(.secondary)
            Text(content.text)
                .strikethrough(content.done)
                .foregroundStyle(content.done ? .secondary : .primary)
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(content.done ? "Done" : "Not done")
    }
}
