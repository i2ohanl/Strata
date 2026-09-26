//
//  ProjectPage.swift
//  Strata
//

import SwiftUI

/// A project opened from the sidebar (§4, "Project surface"). For now only
/// the header: title and description on the left, last-updated and delete on
/// the right. The body — the project's events, tasks, clouds and notes —
/// comes later and is left empty.
///
/// There is no "created" date: §5 dropped `created_at`, and nothing else
/// stored can recover it.
struct ProjectPage: View {
    let project: Block
    var onEdit: () -> Void
    var onDelete: () throws -> Void

    @State private var isConfirmingDelete = false
    @State private var deleteError: String?

    var body: some View {
        if case let .project(content) = project.kind {
            VStack(spacing: 0) {
                header(content)
                Divider()
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .alert("Delete “\(content.title)”?", isPresented: $isConfirmingDelete) {
                Button("Delete Project", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Everything in this project — its events, tasks, clouds and notes — will be deleted along with it.")
            }
            .alert("Couldn't delete project",
                   isPresented: Binding(get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteError ?? "")
            }
        }
    }

    private func header(_ content: ProjectContent) -> some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(content.title)
                    .font(.largeTitle.weight(.semibold))
                    .textSelection(.enabled)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    description(content)
                    EditIconButton(action: onEdit)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 12) {
                Text("Updated \(project.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Button {
                    isConfirmingDelete = true
                } label: {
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
    private func description(_ content: ProjectContent) -> some View {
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

    private func delete() {
        do {
            try onDelete()
        } catch {
            deleteError = error.localizedDescription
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
