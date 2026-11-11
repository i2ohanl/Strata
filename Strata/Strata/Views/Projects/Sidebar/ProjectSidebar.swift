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

    var body: some View {
        VStack(spacing: 0) {
            List(selection: rowSelection) {
                Section("Projects") {
                    ForEach(store.projects) { project in
                        ProjectRow(
                            project: project,
                            isShownOnCalendar: mode == .calendar ? shownOnCalendar(project.id) : nil)
                            .tag(project.id)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.callout)
                            .foregroundStyle(.danger)
                    }
                }
            }
            .listStyle(.sidebar)

            Divider()

            Button(action: onNewProject) {
                Label("New Project", systemImage: "plus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(HoverButtonStyle())
            .padding(10)
        }
        .onAppear(perform: load)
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
