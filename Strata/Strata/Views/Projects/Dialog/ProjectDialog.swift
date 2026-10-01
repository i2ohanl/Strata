//
//  ProjectDialog.swift
//  Strata
//

import SwiftUI

/// The centred project modal, used both to create a project and to edit one.
/// It is drawn over the whole window with a dimming layer beneath, so the
/// sidebar is visibly and actually disabled while it is up: creating or
/// editing is a committed step, not an inline edit.
struct ProjectDialog: View {
    var heading: String
    var confirmLabel: String
    var onCancel: () -> Void
    var onConfirm: (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void

    @State private var title: String
    @State private var description: String
    @State private var color: ProjectPalette
    @State private var isPickingColor = false
    @State private var error: String?

    /// A blank dialog for a new project.
    init(onCancel: @escaping () -> Void,
         onCreate: @escaping (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void) {
        self.heading = "New Project"
        self.confirmLabel = "Create"
        self.onCancel = onCancel
        self.onConfirm = onCreate
        _title = State(initialValue: "")
        _description = State(initialValue: "")
        _color = State(initialValue: .defaultProject)
    }

    /// A dialog pre-filled from an existing project. A stored colour that is
    /// not one of the seven swatches starts the picker on the default.
    init(editing content: ProjectContent,
         onCancel: @escaping () -> Void,
         onSave: @escaping (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void) {
        self.heading = "Edit Project"
        self.confirmLabel = "Save"
        self.onCancel = onCancel
        self.onConfirm = onSave
        _title = State(initialValue: content.title)
        _description = State(initialValue: content.description ?? "")
        _color = State(initialValue: content.color.flatMap(ProjectPalette.init(hex:)) ?? .defaultProject)
    }

    @FocusState private var isTitleFocused: Bool
    @FocusState private var isDescriptionFocused: Bool

    /// Keeps the description short enough to read as a subtitle on the
    /// project page rather than a body of text.
    static let descriptionLimit = 200

    private var canConfirm: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            // Swallows clicks as well as dimming — nothing beneath is reachable.
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            dialog
        }
        .onAppear { isTitleFocused = true }
    }

    private var dialog: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text(heading)
                    .font(.title2.weight(.semibold))

                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel("Name")
                    HStack(spacing: 12) {
                        TextField("", text: $title)
                            .focused($isTitleFocused)
                            .dialogField(focused: isTitleFocused)

                        colorButton
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        fieldLabel("Description")
                        Text("optional")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    TextField("What this project is for…", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                        .focused($isDescriptionFocused)
                        .dialogField(focused: isDescriptionFocused)
                        // Typing or pasting past the limit is cut back to it.
                        .onChange(of: description) { _, text in
                            if text.count > Self.descriptionLimit {
                                description = String(text.prefix(Self.descriptionLimit))
                            }
                        }

                    Text("\(description.count)/\(Self.descriptionLimit)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(description.count >= Self.descriptionLimit
                                         ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tertiary))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                if let error {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(HoverButtonStyle())
                Button(confirmLabel, action: confirm)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(HoverButtonStyle(prominent: true))
                    .disabled(!canConfirm)
            }
        }
        .padding(20)
        .frame(width: 420)
        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
    }

    private var colorButton: some View {
        Button {
            isPickingColor = true
        } label: {
            Circle()
                .fill(Color(color.assetName))
                .overlay(Circle().strokeBorder(.black.opacity(0.15)))
                .frame(width: 28, height: 28)
                .swatchRing(.hover)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Colour")
        .popover(isPresented: $isPickingColor, arrowEdge: .bottom) {
            PalettePicker(selection: $color) { isPickingColor = false }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
    }

    private func confirm() {
        guard canConfirm else { return }
        do {
            try onConfirm(title, color, description)
        } catch {
            self.error = "Couldn't \(confirmLabel.lowercased()) project: \(error.localizedDescription)"
        }
    }
}

private extension View {
    /// A text field drawn by us, not the system: `.plain` renders no chrome,
    /// so there is no system focus ring. Focus is shown by the 1pt border
    /// taking the accent colour — no glow, no animation.
    func dialogField(focused: Bool) -> some View {
        self
            .textFieldStyle(.plain)
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(focused ? AnyShapeStyle(.tint) : AnyShapeStyle(.gray.opacity(0.45))))
            // `.plain` also loses the system I-beam over the padded box, so
            // set it ourselves for the whole drawn field, not just the text.
            .onHover { hovering in
                if hovering { NSCursor.iBeam.push() } else { NSCursor.pop() }
            }
    }
}
