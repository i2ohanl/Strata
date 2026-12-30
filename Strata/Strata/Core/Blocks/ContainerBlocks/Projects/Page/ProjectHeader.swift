//
//  ProjectHeader.swift
//  Strata
//

import SwiftUI

/// No "created" date: the schema dropped `created_at`, and nothing else stored can recover it.
struct ProjectHeader: View {
    let content: ProjectContent
    let updatedAt: Date
    let areas: [Block]
    let areaID: UUID
    /// True while a field has the caret, so Edit ▸ Undo goes to the field instead of the block history.
    @Binding var isEditing: Bool
    var onSave: (_ title: String, _ color: ColorPalette, _ description: String) throws -> Void
    var onMove: (AreaChoice) throws -> Void
    var onDelete: () -> Void

    private enum Field { case title, description }

    @State private var title: String
    @State private var description: String
    @State private var isNamingArea = false
    @State private var saveError: String?
    @State private var pendingSave: Task<Void, Never>?
    @FocusState private var focus: Field?

    init(content: ProjectContent, updatedAt: Date, areas: [Block], areaID: UUID, isEditing: Binding<Bool>,
         onSave: @escaping (_ title: String, _ color: ColorPalette, _ description: String) throws -> Void,
         onMove: @escaping (AreaChoice) throws -> Void,
         onDelete: @escaping () -> Void) {
        self.content = content
        self.updatedAt = updatedAt
        self.areas = areas
        self.areaID = areaID
        self._isEditing = isEditing
        self.onSave = onSave
        self.onMove = onMove
        self.onDelete = onDelete
        _title = State(initialValue: content.title)
        _description = State(initialValue: content.description ?? "")
    }

    /// A stored colour that is not one of the swatches shows as the default.
    private var color: ColorPalette {
        content.color.flatMap(ColorPalette.init(hex:)) ?? .defaultSwatch
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProjectAreaMenu(areas: areas, areaID: areaID, isNaming: $isNamingArea, onMove: move)
                .padding(.leading, 23)

            HStack(spacing: 6) {
                ProjectColorBar(color: color) { picked in
                    save(color: picked)
                }
                TextField("Project name", text: $title)
                    .textFieldStyle(.plain)
                    .font(.largeTitle.weight(.semibold))
                    .focused($focus, equals: .title)
                    .onSubmit { save() }
                    .onChange(of: title) { scheduleSave() }
                metadata
                    .padding(.leading, 24)
            }

            TextField("Add project description", text: $description, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.title3)
                .foregroundStyle(.secondary)
                .lineLimit(1...3)
                .focused($focus, equals: .description)
                .onSubmit { save() }
                // Typing or pasting past the limit is cut back to it,
                // and a line break is a Return that submitted, not a character.
                .onChange(of: description) { _, text in
                    let cleaned = String(text.replacingOccurrences(of: "\n", with: "")
                        .prefix(ProjectDialog.descriptionLimit))
                    if cleaned != text { description = cleaned }
                    scheduleSave()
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
        .padding(.leading, 24)
        .padding(.trailing, 16)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .onChange(of: focus) { old, new in
            isEditing = new != nil || isNamingArea
            if old == .title, new != .title, title.trimmed.isEmpty { title = content.title }
        }
        .onChange(of: isNamingArea) { _, naming in isEditing = naming || focus != nil }
        // Leaving the page mid-edit stores what was typed. A failure has nowhere to show,
        // and the page may be gone because it was deleted.
        .onDisappear {
            pendingSave?.cancel()
            try? commit(color: color)
        }
    }

    private var metadata: some View {
        HStack(spacing: 12) {
            Text("Updated \(updatedAt.formatted(.dateTime.day().month(.abbreviated).year())) \(updatedAt.formatted(date: .omitted, time: .shortened))")
                .font(.callout)
                .foregroundStyle(.secondary)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.body)
                    .foregroundStyle(.quietDanger)
            }
            .buttonStyle(IconButtonStyle())
            .padding(.trailing, -IconButtonStyle.glyphInset)
            .help("Delete project")
            .accessibilityLabel("Delete Project")
        }
    }

    /// A blank title is left for Return or leaving the page to put back, not saved mid-edit.
    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task {
            try? await Task.sleep(for: BlockTextField.pause)
            guard !Task.isCancelled, !title.trimmed.isEmpty else { return }
            save()
        }
    }

    private func save(color: ColorPalette? = nil) {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            try commit(color: color ?? self.color)
            saveError = nil
        } catch {
            saveError = "Couldn't save project: \(error.localizedDescription)"
        }
    }

    private func move(to area: AreaChoice) {
        do {
            try onMove(area)
            saveError = nil
        } catch {
            saveError = "Couldn't move project: \(error.localizedDescription)"
        }
    }

    /// A blank title is put back to the stored one rather than saved.
    private func commit(color: ColorPalette) throws {
        if title.trimmed.isEmpty {
            title = content.title
        }
        let trimmedTitle = title.trimmed
        let trimmedDescription = description.trimmed

        guard trimmedTitle != content.title
                || trimmedDescription != (content.description ?? "")
                || color.hex != content.color else { return }
        try onSave(trimmedTitle, color, trimmedDescription)
    }
}

/// The project's area in small grey text. Clicking it offers the others, or a field to name a new one.
private struct ProjectAreaMenu: View {
    let areas: [Block]
    let areaID: UUID
    @Binding var isNaming: Bool
    var onMove: (AreaChoice) -> Void

    @State private var isHovered = false

    var body: some View {
        Group {
            if isNaming {
                AreaNameField(initialName: "", onSave: { name in
                    isNaming = false
                    if let name = name.trimmedOrNil { onMove(.new(name)) }
                }, onCancel: { isNaming = false })
                .frame(maxWidth: 240)
            } else {
                Menu {
                    AreaMenuItems(
                        areas: areas,
                        selection: Binding(get: { areaID }, set: { onMove(.existing($0)) }),
                        onNewArea: { isNaming = true })
                } label: {
                    Text(areas.first { $0.id == areaID }?.areaTitle ?? "")
                        .lineLimit(1)
                        .foregroundStyle(isHovered ? .primary : .secondary)
                        .contentShape(Rectangle())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .onHover { isHovered = $0 }
                .pointerStyle(.link)
                .help("Move to another area")
                .accessibilityLabel("Area")
            }
        }
        .font(.callout)
    }
}

private struct ProjectColorBar: View {
    let color: ColorPalette
    var onPick: (ColorPalette) -> Void

    @State private var isPicking = false
    @State private var isHovered = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(color.assetName))
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.outline))
                .frame(width: 9, height: 34)
                .opacity(isHovered ? .strong : nil)
                // A wider grab area than the bar itself.
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .pointerStyle(.link)
        .help("Change colour")
        .accessibilityLabel("Colour")
        .popover(isPresented: $isPicking, arrowEdge: .bottom) {
            PalettePicker(selection: Binding(get: { color }, set: onPick)) { isPicking = false }
        }
    }
}
