//
//  ProjectDialog.swift
//  Strata
//

import SwiftUI

/// Creates a project, or an area from its second tab.
struct ProjectDialog: View {
    let areas: [Block]
    let defaultAreaID: UUID
    var onCancel: () -> Void
    var onCreate: (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void
    var onCreateArea: (_ title: String, _ parentID: UUID?) throws -> Void

    private enum Tab: String, CaseIterable {
        case project = "Project"
        case area = "Area"
    }

    @State private var tab = Tab.project
    @State private var title = ""
    @State private var description = ""
    @State private var color = ColorPalette.defaultSwatch
    @State private var areaID: UUID
    @State private var newAreaName: String?
    @State private var parentAreaID: UUID?
    @State private var error: String?
    /// The Area tab keeps the Project tab's height, so switching never moves the tabs or the buttons.
    @State private var projectFieldsHeight: CGFloat = 0

    init(areas: [Block], defaultAreaID: UUID,
         onCancel: @escaping () -> Void,
         onCreate: @escaping (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void,
         onCreateArea: @escaping (_ title: String, _ parentID: UUID?) throws -> Void) {
        self.areas = areas
        self.defaultAreaID = defaultAreaID
        self.onCancel = onCancel
        self.onCreate = onCreate
        self.onCreateArea = onCreateArea
        _areaID = State(initialValue: defaultAreaID)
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
        .onChange(of: tab) {
            error = nil
            isTitleFocused = true
        }
    }

    private var dialog: some View {
        VStack(alignment: .leading, spacing: 18) {
            DialogTabBar(tabs: Tab.allCases, selection: $tab, accent: .accentColor,
                         hasNumberShortcuts: true, label: \.rawValue)

            VStack(alignment: .leading, spacing: 14) {
                nameField

                switch tab {
                case .project:
                    projectFields
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { projectFieldsHeight = $0 }
                case .area:
                    parentAreaField
                        .frame(minHeight: projectFieldsHeight, alignment: .top)
                }

                if let error {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.danger)
                }
            }

            footer
        }
        .padding(20)
        .frame(width: 420)
        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("Name")
            HStack(spacing: 12) {
                TextField("", text: $title)
                    .focused($isTitleFocused)
                    .dialogField(focused: isTitleFocused)

                if tab == .project {
                    ColorCircleButton(shown: Color(color.assetName), selection: $color)
                }
            }
        }
    }

    private var projectFields: some View {
        VStack(alignment: .leading, spacing: 14) {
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
        }
    }

    /// Other projects is left out: it holds no sub-areas.
    private var parentAreaField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("Inside")
            ParentAreaMenuField(areas: areas.filter { $0.id != defaultAreaID }, selection: $parentAreaID)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", action: onCancel)
                // While an area is being named, Escape only brings its menu back.
                .keyboardShortcut(isNamingArea ? nil : .cancelAction)
                .buttonStyle(HoverButtonStyle())
            Button("Create \(tab.rawValue.lowercased())", action: create)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(HoverButtonStyle(prominent: true))
                .disabled(!canCreate)
        }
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
            switch tab {
            case .project: try onCreate(title, color, description, areaChoice)
            case .area: try onCreateArea(title, parentAreaID)
            }
        } catch {
            self.error = "Couldn't create \(tab.rawValue.lowercased()): \(error.localizedDescription)"
        }
    }
}
