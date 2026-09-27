//
//  TodoBlockView.swift
//  Strata
//

import SwiftUI

/// A checklist line. A done todo is struck through and dimmed. The box
/// toggles; the words beside it are a field from the list, edited in place.
struct TodoBlockView<Field: View>: View {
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
