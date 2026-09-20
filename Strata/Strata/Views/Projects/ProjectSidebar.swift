//
//  ProjectSidebar.swift
//  Strata
//

import SwiftUI

/// The project list (§4, "Project surface"). Visibility toggles and the
/// project page come later; for now a row is a coloured dot and a name.
///
/// Two parts, stacked: the list, which scrolls, and beneath it a pinned
/// "New Project" button that is not a row. The list ends where the button
/// begins, so however long the list gets the button stays put.
struct ProjectSidebar: View {
    @Environment(ProjectStore.self) private var store

    /// The project to show selected — set briefly after a create.
    var highlightedProjectID: UUID?
    var onNewProject: () -> Void

    @State private var selection: UUID?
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
                            .foregroundStyle(.red)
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
        .onChange(of: highlightedProjectID) { _, id in
            selection = id
        }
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

struct ProjectRow: View {
    let project: Block

    var body: some View {
        if case let .project(content) = project.kind {
            Label {
                Text(content.title)
                    .lineLimit(1)
            } icon: {
                Circle()
                    .fill(Color.project(stored: content.color))
                    .frame(width: 12, height: 12)
            }
        }
    }
}
