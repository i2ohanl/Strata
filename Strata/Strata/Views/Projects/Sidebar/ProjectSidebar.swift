//
//  ProjectSidebar.swift
//  Strata
//

import SwiftUI

struct ProjectSidebar: View {
    @Environment(ProjectStore.self) private var store

    @Binding var selection: UUID?
    var onNewProject: () -> Void

    @State private var loadError: String?

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $selection) {
                Section("Projects") {
                    ForEach(store.projects) { project in
                        ProjectRow(project: project)
                            .tag(project.id)
                    }

                    if let loadError {
                        Text(loadError)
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

    private func load() {
        do {
            try store.load()
            loadError = nil
        } catch {
            loadError = "Couldn't load projects: \(error.localizedDescription)"
        }
    }
}
