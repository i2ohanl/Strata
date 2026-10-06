//
//  ProjectDialog.swift
//  Strata
//

import SwiftUI

/// The centred modal for creating a project. It is drawn over the whole
/// window with a dimming layer beneath, so the sidebar is visibly and
/// actually disabled while it is up. Editing an existing project is done in
/// place, in `ProjectHeader`.
struct ProjectDialog: View {
    var onCancel: () -> Void
    var onConfirm: (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void

    @State private var title: String
    @State private var description: String
    @State private var color: ProjectPalette
    @State private var error: String?

    /// A blank dialog for a new project.
    init(onCancel: @escaping () -> Void,
         onCreate: @escaping (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void) {
        self.onCancel = onCancel
        self.onConfirm = onCreate
        _title = State(initialValue: "")
        _description = State(initialValue: "")
        _color = State(initialValue: .defaultProject)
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
                Text("New Project")
                    .font(.title2.weight(.semibold))

                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel("Name")
                    HStack(spacing: 12) {
                        TextField("", text: $title)
                            .focused($isTitleFocused)
                            .dialogField(focused: isTitleFocused)

                        ColorCircleButton(shown: Color(color.assetName), selection: $color)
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
                Button("Create", action: confirm)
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
            self.error = "Couldn't create project: \(error.localizedDescription)"
        }
    }
}
