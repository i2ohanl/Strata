//
//  TodoBlockView.swift
//  Strata
//

import SwiftUI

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
