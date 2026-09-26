//
//  TodoBlockView.swift
//  Strata
//

import SwiftUI

/// A checklist line. A done todo is struck through and dimmed. Only the box
/// toggles — the text stays selectable, and will be where editing the words
/// happens.
struct TodoBlockView: View {
    let content: TodoContent
    var onToggle: () -> Void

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

            Text(content.text)
                .strikethrough(content.done)
                .foregroundStyle(content.done ? .secondary : .primary)
                .textSelection(.enabled)
                .accessibilityHidden(true)
        }
    }
}
