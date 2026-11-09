//
//  NoteBlockView.swift
//  Strata
//

import SwiftUI

/// The note page isn't built yet, so the tap does nothing.
struct NoteBlockView: View {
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
