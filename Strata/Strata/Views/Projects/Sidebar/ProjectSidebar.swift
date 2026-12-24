//
//  ProjectSidebar.swift
//  Strata
//

import SwiftUI

struct ProjectSidebar: View {
    @Environment(ProjectStore.self) var store
    @Environment(StreakStore.self) var streakStore

    let mode: MainMode
    @Binding var selection: UUID?
    /// Off while a dialog is open.
    var allowsShortcuts = true
    var onOpenProject: (UUID) -> Void
    var onNewProject: () -> Void

    @State private var errorMessage: String?
    /// A fresh id per New Area, so the list never hands back the last attempt's row.
    @State var newArea: SidebarRows.NewArea?
    @State var renamingAreaID: UUID?
    @State var areaPendingDelete: Block?
    @FocusState var isListFocused: Bool
    @FocusState var streakCardFocus: StreakCardFocus?
    @State var highlight = SidebarHighlight()

    var body: some View {
        VStack(spacing: 0) {
            let rows = sidebarRows
            ScrollViewReader { proxy in
                List(selection: rowSelection) {
                    ForEach(rows.rows) { row in
                        rowView(row)
                            .padding(.leading, CGFloat(rows.depths[row.id] ?? 0) * Self.indent)
                    }
                    .onMove { source, destination in
                        guard let first = source.first, let move = rows.move(from: first, to: destination) else { return }
                        withAnimation(.snappy) { perform { try apply(move) } }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.callout)
                            .foregroundStyle(.danger)
                    }
                }
                .listStyle(.sidebar)
                .focused($isListFocused)
                .onKeyPress(phases: [.down, .repeat]) { handleKey($0, in: rows) }
                .onChange(of: isListFocused) { _, focused in
                    if focused, NSApp.currentEvent?.type == .keyDown {
                        highlight.enter(at: startRowID(in: rows))
                    }
                }
                .onChange(of: rows) { _, rows in
                    highlight.follow(rows)
                }
                .onChange(of: highlight.shownRowID) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
            }

            StreakCard(
                allowsHidingBadges: mode == .calendar, focus: $streakCardFocus,
                onLeave: { leaveStreakCard($0, in: rows) })

            Divider()

            Menu {
                Button("New Project", action: onNewProject)
                Button("New Area") { newArea = SidebarRows.NewArea(id: UUID()) }
            } label: {
                Label("New", systemImage: "plus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(HoverButtonStyle(shape: .standardBox))
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
        }
        .focusedSceneValue(\.areaActions, areaActions)
        .onAppear(perform: load)
        .alert(
            "Delete “\(areaPendingDelete?.areaTitle ?? "")”?",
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

    private var sidebarRows: SidebarRows {
        SidebarRows(
            areas: store.areas.map { area in
                SidebarRows.Area(
                    id: area.id,
                    parentID: area.parentID,
                    projectIDs: store.projects(in: area).map(\.id),
                    isCollapsed: store.collapsedAreaIDs.contains(area.id))
            },
            defaultAreaID: store.defaultAreaID,
            newArea: newArea)
    }

    private func apply(_ move: SidebarRows.Move) throws {
        switch move {
        case let .project(id, areaID, index):
            try store.moveProject(id: id, toArea: areaID, at: index)
        case let .area(id, parentID, index):
            try store.moveArea(id: id, into: parentID, at: index)
        }
    }

    func toggleCollapsed(_ areaID: UUID) {
        let isCollapsed = store.collapsedAreaIDs.contains(areaID)
        withAnimation(.snappy) { perform { try store.setCollapsed(!isCollapsed, areaID: areaID) } }
    }

    func nameNewArea(inside area: Block) {
        withAnimation(.snappy) {
            perform { try store.setCollapsed(false, areaID: area.id) }
            newArea = SidebarRows.NewArea(id: UUID(), parentID: area.id)
        }
    }

    /// Per level: puts a row's colour bar or chevron under its area's name.
    private static let indent: CGFloat = 16

    func perform(_ action: () throws -> Void) {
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
            Binding(get: { selection }, set: { id in
                highlight.noteClick(on: id)
                selection = id
            })
        case .calendar:
            Binding(get: { nil }, set: { id in
                highlight.noteClick(on: id)
                if let id { onOpenProject(id) }
            })
        }
    }

    func filterState(of projectIDs: [UUID]) -> CalendarFilterState? {
        mode == .calendar && !projectIDs.isEmpty ? store.calendarFilterState(of: projectIDs) : nil
    }

    func shownOnCalendar(_ projectID: UUID) -> Binding<Bool> {
        Binding(
            get: { !store.hiddenCalendarProjectIDs.contains(projectID) },
            set: { setShown($0, [projectID]) })
    }

    func setShown(_ shown: Bool, _ projectIDs: [UUID]) {
        do {
            try store.setShownOnCalendar(shown, projectIDs: projectIDs)
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't save the calendar filter: \(error.localizedDescription)"
        }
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
