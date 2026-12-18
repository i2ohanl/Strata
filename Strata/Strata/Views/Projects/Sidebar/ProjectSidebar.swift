//
//  ProjectSidebar.swift
//  Strata
//

import SwiftUI

struct ProjectSidebar: View {
    @Environment(ProjectStore.self) private var store

    let mode: MainMode
    @Binding var selection: UUID?
    var onOpenProject: (UUID) -> Void
    var onNewProject: () -> Void

    @State private var errorMessage: String?
    /// A fresh id per New Area, so the list never hands back the last attempt's row.
    @State private var newAreaSession: UUID?
    @State private var renamingAreaID: UUID?
    @State private var areaPendingDelete: Block?

    var body: some View {
        VStack(spacing: 0) {
            List(selection: rowSelection) {
                ForEach(shownAreas) { area in
                    if area.id == store.defaultAreaID, newAreaSession != nil {
                        newAreaRow
                    }
                    areaRows(area)
                }
                if newAreaSession != nil, store.defaultArea.map(shownAreas.contains) != true {
                    newAreaRow
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.danger)
                }
            }
            .listStyle(.sidebar)

            Divider()

            Menu {
                Button("New Project", action: onNewProject)
                Button("New Area") { newAreaSession = UUID() }
            } label: {
                Label("New", systemImage: "plus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(HoverButtonStyle())
            .padding(10)
        }
        .onAppear(perform: load)
        .alert(
            "Delete “\(areaPendingDelete.map(areaTitle) ?? "")”?",
            isPresented: Binding(get: { areaPendingDelete != nil }, set: { if !$0 { areaPendingDelete = nil } })
        ) {
            Button("Delete", role: .destructive) {
                if let area = areaPendingDelete { perform { try store.deleteArea(id: area.id) } }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The area is removed for good.")
        }
    }

    /// Other projects is hidden while it holds nothing.
    private var shownAreas: [Block] {
        store.areas.filter { $0.id != store.defaultAreaID || !$0.children.isEmpty }
    }

    @ViewBuilder
    private func areaRows(_ area: Block) -> some View {
        let isExpanded = !store.collapsedAreaIDs.contains(area.id)
        AreaRow(
            title: areaTitle(area),
            isExpanded: isExpanded,
            isFixed: area.id == store.defaultAreaID,
            isEmpty: area.children.isEmpty,
            isRenaming: Binding(
                get: { renamingAreaID == area.id },
                set: { renamingAreaID = $0 ? area.id : nil }),
            onToggle: { withAnimation(.snappy) { perform { try store.setCollapsed(isExpanded, areaID: area.id) } } },
            onRename: { name in perform { try store.renameArea(id: area.id, title: name) } },
            onDelete: { areaPendingDelete = area })

        if isExpanded {
            ForEach(store.projects(in: area)) { project in
                ProjectRow(
                    project: project,
                    isShownOnCalendar: mode == .calendar ? shownOnCalendar(project.id) : nil)
                    .padding(.leading, Self.projectIndent)
                    .tag(project.id)
            }
        }
    }

    private var newAreaRow: some View {
        AreaRow(
            title: "",
            isExpanded: true,
            isFixed: true,
            isEmpty: true,
            isRenaming: Binding(get: { newAreaSession != nil }, set: { if !$0 { newAreaSession = nil } }),
            onToggle: {},
            onRename: { name in perform { try store.createArea(title: name) } },
            onDelete: {})
            .id(newAreaSession)
    }

    /// Puts a project's colour bar under its area's name.
    private static let projectIndent: CGFloat = 16

    private func areaTitle(_ area: Block) -> String {
        guard case let .area(content) = area.payload else { return "" }
        return content.title
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// In the calendar no row stays selected, so a click on any row, the current project's included, opens it.
    private var rowSelection: Binding<UUID?> {
        switch mode {
        case .project:
            $selection
        case .calendar:
            Binding(get: { nil }, set: { id in if let id { onOpenProject(id) } })
        }
    }

    private func shownOnCalendar(_ projectID: UUID) -> Binding<Bool> {
        Binding(
            get: { !store.hiddenCalendarProjectIDs.contains(projectID) },
            set: { shown in
                do {
                    try store.setShownOnCalendar(shown, projectID: projectID)
                    errorMessage = nil
                } catch {
                    errorMessage = "Couldn't save the calendar filter: \(error.localizedDescription)"
                }
            })
    }

    private func load() {
        do {
            try store.load()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load projects: \(error.localizedDescription)"
        }
    }
}
