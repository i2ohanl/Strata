//
//  ProjectDialog.swift
//  Strata
//

import SwiftUI

/// Creates a project, or an area from its second tab.
struct ProjectDialog: View {
    let areas: [Block]
    let projects: [Block]
    let defaultAreaID: UUID
    var onCancel: () -> Void
    var onCreate: (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void
    var onCreateArea: (_ title: String, _ parentID: UUID?) throws -> Void

    enum Tab: String, CaseIterable {
        case project = "Project"
        case area = "Area"
    }

    @State private var tab: Tab
    @State private var title = ""
    @State private var description = ""
    @State private var color = ColorPalette.defaultSwatch
    @State private var areaID: UUID
    @State private var newAreaName: String?
    @State private var parentAreaID: UUID?
    @State private var error: String?

    init(startingOn tab: Tab = .project, areas: [Block], projects: [Block], defaultAreaID: UUID,
         onCancel: @escaping () -> Void,
         onCreate: @escaping (_ title: String, _ color: ColorPalette, _ description: String, _ area: AreaChoice) throws -> Void,
         onCreateArea: @escaping (_ title: String, _ parentID: UUID?) throws -> Void) {
        self.areas = areas
        self.projects = projects
        self.defaultAreaID = defaultAreaID
        self.onCancel = onCancel
        self.onCreate = onCreate
        self.onCreateArea = onCreateArea
        _tab = State(initialValue: tab)
        _areaID = State(initialValue: defaultAreaID)
    }

    /// The field whose menu or pop-out is showing.
    @State private var openField: ProjectDialogFocus?
    @FocusState private var focus: ProjectDialogFocus?

    /// Keeps the description short enough to read as a subtitle.
    static let descriptionLimit = 200
    /// The count stays out of the way until the limit is near.
    private static let descriptionCountStart = 150

    private static let size = CGSize(width: 800, height: 440)
    private static let bandTop: CGFloat = 92
    /// A deeply nested band stops moving right here, so its label stays readable.
    private static let maxBandInset: CGFloat = 140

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
        .onChange(of: tab) {
            error = nil
            if focus != .tabs { focus = .title }
        }
        .dialogFocus($focus, stops: stops, openField: $openField)
    }

    private var stops: [ProjectDialogFocus] {
        switch tab {
        case .project: ProjectDialogFocus.projectStops(isNamingArea: newAreaName != nil)
        case .area: ProjectDialogFocus.areaStops
        }
    }

    private var dialog: some View {
        let placement = placement
        return ZStack(alignment: .topLeading) {
            SidebarPlacementColumn(placement: placement, areas: areas, projects: projects,
                                   newAreaName: newAreaName?.trimmed ?? "", bandTop: Self.bandTop)

            // Set in by the track's own padding, so the first tab's box lines up with the title.
            DialogTypeTabs(tabs: Tab.allCases, selection: $tab, label: \.rawValue, stop: .tabs, focus: $focus)
                .padding(.leading, DialogMetrics.sideColumnWidth + DialogMetrics.formInset - 3)
                .padding(.top, DialogMetrics.topRowTop)

            VStack(alignment: .leading, spacing: 0) {
                band(depth: placement.depth)
                form
                    .padding(.leading, DialogMetrics.sideColumnWidth + DialogMetrics.formInset)
                    .padding(.trailing, DialogMetrics.trailingInset)
                Spacer(minLength: 0)
                DialogFooter(confirmTitle: "Create \(tab.rawValue.lowercased())", canConfirm: canCreate,
                             // While an area is being named, Escape only brings its menu back.
                             cancelsOnEscape: focus != .newAreaName,
                             cancelStop: .cancel, confirmStop: .create, focus: $focus,
                             onCancel: onCancel, onConfirm: create)
                    .padding(.leading, DialogMetrics.sideColumnWidth + DialogMetrics.formInset)
                    .padding(.trailing, 20)
                    .padding(.bottom, 18)
            }
            .padding(.top, Self.bandTop)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(.thickMaterial, in: DialogMetrics.cardShape)
        .clipShape(DialogMetrics.cardShape)
        .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    // MARK: - Band

    private func band(depth: Int) -> some View {
        DialogBand(fill: tab == .project ? Color(color.assetName) : .areaBand,
                   isOutlined: title.trimmedOrNil == nil,
                   leadingInset: min(12 + CGFloat(depth) * DialogMetrics.sidebarIndent, Self.maxBandInset)) {
            HStack(spacing: 6) {
                switch tab {
                case .project: PlacementColorBar()
                case .area: Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).frame(width: 10)
                }
                Text(placeName)
            }
        } title: {
            DialogBandTitle(placeholder: "New \(tab.rawValue.lowercased())", text: $title)
                .focused($focus, equals: .title)
        }
    }

    private var placement: NewBlockPlacement {
        let members = areas.map { area in
            SidebarRows.Area(id: area.id, parentID: area.parentID,
                             projectIDs: projects.filter { $0.parentID == area.id }.map(\.id), isCollapsed: false)
        }
        return NewBlockPlacement(areas: members, defaultAreaID: defaultAreaID, destination: destination)
    }

    private var destination: NewBlockPlacement.Destination {
        switch tab {
        case .area:
            .area(inside: parentAreaID)
        case .project:
            switch areaChoice {
            case let .existing(id): .project(inArea: id)
            case .new: .projectInNewArea
            }
        }
    }

    private var placeName: String {
        let area: String?
        switch destination {
        case let .project(id): area = areaTitle(id)
        case .projectInNewArea: area = newAreaName?.trimmed
        case let .area(id): area = id.flatMap(areaTitle)
        }
        return area.map { "In \($0)" } ?? "Top level"
    }

    private func areaTitle(_ id: UUID) -> String? {
        areas.first { $0.id == id }?.areaTitle
    }

    // MARK: - Fields

    private var form: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(.danger)
                    .lineLimit(2)
                    .padding(.top, 13)
            }

            switch tab {
            case .project: projectFields
            case .area: parentAreaField
            }
        }
    }

    private var projectFields: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 20) {
                AreaMenuField(areas: areas, selection: $areaID, newAreaName: $newAreaName,
                              focus: $focus, isOpen: isOpen(.area))
                DialogColorField(name: color.name, shown: Color(color.assetName), selection: $color,
                                 stop: .color, focus: $focus, isOpen: isOpen(.color))
            }

            DialogFormField(label: "Description", note: descriptionCount) {
                TextField("What this project is for", text: $description, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...4)
                    .focused($focus, equals: .description)
                    .dialogFieldFocus(focus == .description)
                    .onChange(of: description) { _, text in
                        if text.count > Self.descriptionLimit {
                            description = String(text.prefix(Self.descriptionLimit))
                        }
                    }
            }
        }
        .padding(.top, fieldsTop)
    }

    private var descriptionCount: String? {
        description.count >= Self.descriptionCountStart ? "\(description.count)/\(Self.descriptionLimit)" : nil
    }

    /// Other projects is left out: it holds no sub-areas.
    private var parentAreaField: some View {
        ParentAreaMenuField(areas: areas.filter { $0.id != defaultAreaID }, selection: $parentAreaID,
                            focus: $focus, isOpen: isOpen(.area))
            .padding(.top, fieldsTop)
    }

    private func isOpen(_ field: ProjectDialogFocus) -> Binding<Bool> {
        Binding(get: { openField == field }, set: { openField = $0 ? field : nil })
    }

    private var fieldsTop: CGFloat { error == nil ? 24 : 16 }

    // MARK: - Creating

    /// A new area left unnamed falls back to the one picked before it.
    private var areaChoice: AreaChoice {
        newAreaName?.trimmedOrNil.map(AreaChoice.new) ?? .existing(areaID)
    }

    private func create() {
        guard canCreate else {
            focus = .title
            return
        }
        do {
            switch tab {
            case .project: try onCreate(title, color, description, areaChoice)
            case .area: try onCreateArea(title, parentAreaID)
            }
        } catch {
            self.error = "Couldn't create \(tab.rawValue.lowercased()): \(error.localizedDescription)"
            DialogCaret.moveToEndAfterReturn()
        }
    }
}

/// Picks the area a new one goes inside; `nil` is the top level.
private struct ParentAreaMenuField: View {
    let areas: [Block]
    @Binding var selection: UUID?
    let focus: FocusState<ProjectDialogFocus?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogMenuField(label: "Inside", value: areas.first { $0.id == selection }?.areaTitle ?? Self.topLevel,
                        items: items, stop: .area, focus: focus, isOpen: $isOpen)
    }

    private var items: [PopUpMenu.Item] {
        [PopUpMenu.Item(title: Self.topLevel, isSelected: selection == nil) { selection = nil }]
            + AreaMenuEntry.entries(for: areas).map { entry in
                PopUpMenu.Item(title: entry.title, isSelected: entry.id == selection) { selection = entry.id }
            }
    }

    private static let topLevel = "None (top level)"
}
