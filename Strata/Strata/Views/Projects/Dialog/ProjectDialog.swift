//
//  ProjectDialog.swift
//  Strata
//

import SwiftUI

struct ProjectDialog: View {
    let areas: [Block]
    var onCancel: () -> Void
    var onCreate: (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void

    @State private var title: String
    @State private var description: String
    @State private var color: ColorPalette
    @State private var areaID: UUID
    @State private var newAreaName: String?
    @State private var error: String?

    init(areas: [Block], initialAreaID: UUID,
         onCancel: @escaping () -> Void,
         onCreate: @escaping (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void) {
        self.areas = areas
        self.onCancel = onCancel
        self.onCreate = onCreate
        _title = State(initialValue: "")
        _description = State(initialValue: "")
        _color = State(initialValue: .defaultSwatch)
        _areaID = State(initialValue: initialAreaID)
    }

    @FocusState private var isTitleFocused: Bool
    @FocusState private var isDescriptionFocused: Bool
    @FocusState private var isNamingArea: Bool

    /// Keeps the description short enough to read as a subtitle.
    static let descriptionLimit = 200

    private var canCreate: Bool {
        !title.trimmed.isEmpty
    }

    var body: some View {
        ZStack {
            // Also swallows clicks, so nothing beneath is reachable.
            Color.scrim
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
                    fieldLabel("Area")
                    AreaMenuField(areas: areas, selection: $areaID, newAreaName: $newAreaName, isNaming: $isNamingArea)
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
                        .foregroundStyle(.danger)
                }
            }

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    // While an area is being named, Escape only brings its menu back.
                    .keyboardShortcut(isNamingArea ? nil : .cancelAction)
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
        .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
    }

    /// A new area left unnamed falls back to the one picked before it.
    private var areaChoice: AreaChoice {
        newAreaName?.trimmedOrNil.map(AreaChoice.new) ?? .existing(areaID)
    }

    private func create() {
        guard canCreate else { return }
        do {
            try onCreate(title, color, description, areaChoice)
        } catch {
            self.error = "Couldn't create project: \(error.localizedDescription)"
        }
    }
}
