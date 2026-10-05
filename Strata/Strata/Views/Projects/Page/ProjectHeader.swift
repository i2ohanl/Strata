//
//  ProjectHeader.swift
//  Strata
//

import SwiftUI

/// The top of a project page: title and description on the left, the
/// last-updated date and delete on the right.
///
/// There is no "created" date: §5 dropped `created_at`, and nothing else
/// stored can recover it.
struct ProjectHeader: View {
    let content: ProjectContent
    let updatedAt: Date
    var onEdit: () -> Void
    /// Asks to delete the project. The page owns the confirmation.
    var onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(content.title)
                    .font(.largeTitle.weight(.semibold))
                    .textSelection(.enabled)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    description
                    EditIconButton(action: onEdit)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 12) {
                Text("Updated \(updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Button(action: onDelete) {
                    Label("Delete Project", systemImage: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(HoverButtonStyle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    /// The description, or a quiet prompt when there is none. The prompt is
    /// itself a way into the edit dialog.
    @ViewBuilder
    private var description: some View {
        if let text = content.description {
            Text(text)
                .font(.title3)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        } else {
            Button(action: onEdit) {
                Text("Add project description")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
    }
}

/// A borderless pencil that darkens under the pointer.
private struct EditIconButton: View {
    var action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "pencil")
                .foregroundStyle(isHovered ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .padding(4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("Edit project")
        .accessibilityLabel("Edit project")
    }
}
