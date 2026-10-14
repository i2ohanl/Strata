//
//  ProjectHeader.swift
//  Strata
//

import SwiftUI

/// The top of a project page: colour bar, title and description on the left,
/// the last-updated date and delete on the right.
///
/// The title and description are edited in place. Words are saved on Return
/// and when the field loses focus; a colour is saved as soon as it is picked.
/// A blank title isn't saved — the field goes back to the stored one.
///
/// There is no "created" date: §5 dropped `created_at`, and nothing else
/// stored can recover it.
struct ProjectHeader: View {
    let content: ProjectContent
    let updatedAt: Date
    /// True while either field has the caret, so the page can leave Edit ▸
    /// Undo to the field instead of the block history.
    @Binding var isEditing: Bool
    /// Saves the title, colour and description as they now stand.
    var onSave: (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void
    /// Asks to delete the project. The page owns the confirmation.
    var onDelete: () -> Void

    private enum Field { case title, description }

    @State private var title: String
    @State private var description: String
    @State private var saveError: String?
    @FocusState private var focus: Field?

    init(content: ProjectContent, updatedAt: Date, isEditing: Binding<Bool>,
         onSave: @escaping (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void,
         onDelete: @escaping () -> Void) {
        self.content = content
        self.updatedAt = updatedAt
        self._isEditing = isEditing
        self.onSave = onSave
        self.onDelete = onDelete
        _title = State(initialValue: content.title)
        _description = State(initialValue: content.description ?? "")
    }

    /// A stored colour that is not one of the swatches shows as the default.
    private var color: ProjectPalette {
        content.color.flatMap(ProjectPalette.init(hex:)) ?? .defaultProject
    }

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    ProjectColorBar(color: color) { picked in
                        save(color: picked)
                    }
                    TextField("Project name", text: $title)
                        .textFieldStyle(.plain)
                        .font(.largeTitle.weight(.semibold))
                        .focused($focus, equals: .title)
                        .onSubmit { save() }
                }

                TextField("Add project description", text: $description, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .lineLimit(1...3)
                    .focused($focus, equals: .description)
                    .onSubmit { save() }
                    // Typing or pasting past the limit is cut back to it, and
                    // a line break is a Return that submitted, not a character.
                    .onChange(of: description) { _, text in
                        let cleaned = String(text.replacingOccurrences(of: "\n", with: "")
                            .prefix(ProjectDialog.descriptionLimit))
                        if cleaned != text { description = cleaned }
                    }
                    .padding(.leading, 23)

                if let saveError {
                    Text(saveError)
                        .font(.callout)
                        .foregroundStyle(.danger)
                        .padding(.leading, 23)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 12) {
                Text("Updated \(updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Button(action: onDelete) {
                    Label("Delete Project", systemImage: "trash")
                        .foregroundStyle(.danger)
                }
                .buttonStyle(HoverButtonStyle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .onChange(of: focus) { old, new in
            isEditing = new != nil
            if old != nil && old != new { save() }
        }
        // Leaving the page mid-edit: store what was typed. A failure here has
        // nowhere to show, and the page may be gone because it was deleted.
        .onDisappear { try? commit(color: color) }
    }

    /// Saves the words, and reports a failure under the description.
    private func save(color: ProjectPalette? = nil) {
        do {
            try commit(color: color ?? self.color)
            saveError = nil
        } catch {
            saveError = "Couldn't save project: \(error.localizedDescription)"
        }
    }

    /// Writes only what differs from what's stored. A blank title is put
    /// back to the stored one rather than saved.
    private func commit(color: ProjectPalette) throws {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title = content.title
        }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmedTitle != content.title
                || trimmedDescription != (content.description ?? "")
                || color.hex != content.color else { return }
        try onSave(trimmedTitle, color, trimmedDescription)
    }
}
