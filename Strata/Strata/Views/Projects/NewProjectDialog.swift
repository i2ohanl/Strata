//
//  NewProjectDialog.swift
//  Strata
//

import SwiftUI

/// The centred "New Project" modal. It is drawn over the whole window with a
/// dimming layer beneath, so the sidebar is visibly and actually disabled
/// while it is up: creation is a committed step, not an inline edit.
struct NewProjectDialog: View {
    var onCancel: () -> Void
    var onCreate: (_ title: String, _ color: ProjectPalette, _ description: String) throws -> Void

    @State private var title = ""
    @State private var description = ""
    @State private var color = ProjectPalette.defaultProject
    @State private var isPickingColor = false
    @State private var error: String?

    @FocusState private var isTitleFocused: Bool
    @FocusState private var isDescriptionFocused: Bool

    private var canCreate: Bool {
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
                Button("Create", action: create)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(HoverButtonStyle(prominent: true))
                    .disabled(!canCreate)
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

    private func create() {
        guard canCreate else { return }
        do {
            try onCreate(title, color, description)
        } catch {
            self.error = "Couldn't create project: \(error.localizedDescription)"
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

/// The ring drawn just outside a colour swatch. `.selected` is always on;
/// `.hover` is the same ring, fainter, and only while the pointer is over it.
private enum SwatchRing { case selected, hover }

private struct SwatchRingModifier: ViewModifier {
    let ring: SwatchRing
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if ring == .selected || isHovered {
                    Circle()
                        .strokeBorder(ring == .selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary),
                                      lineWidth: 2)
                        .padding(-3)
                }
            }
            .onHover { isHovered = $0 }
    }
}

private extension View {
    func swatchRing(_ ring: SwatchRing) -> some View {
        modifier(SwatchRingModifier(ring: ring))
    }
}

/// The swatch row shown in the colour popover.
struct PalettePicker: View {
    @Binding var selection: ProjectPalette
    var onPick: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ForEach(ProjectPalette.allCases, id: \.self) { swatch in
                Button {
                    selection = swatch
                    onPick()
                } label: {
                    Circle()
                        .fill(Color(swatch.assetName))
                        .frame(width: 28, height: 28)
                        .swatchRing(swatch == selection ? .selected : .hover)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(describing: swatch))
                .accessibilityAddTraits(swatch == selection ? .isSelected : [])
            }
        }
        .padding(14)
    }
}
