//
//  ProjectMenuField.swift
//  Strata
//

import SwiftUI

struct ProjectMenuField: View {
    let projects: [Block]
    @Binding var selection: UUID
    /// `nil` fills the row.
    var width: CGFloat? = 200

    var body: some View {
        Menu {
            ForEach(projects) { project in
                if case let .project(content) = project.payload {
                    Button(content.title) { selection = project.id }
                }
            }
        } label: {
            MenuFieldLabel(text: chosenProject?.title ?? "", dotColor: chosenProject.map { Color(stored: $0.color) })
                .frame(width: width)
                .frame(maxWidth: width == nil ? .infinity : nil)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Project")
    }

    private var chosenProject: ProjectContent? {
        guard case let .project(content)? = projects.first(where: { $0.id == selection })?.payload else { return nil }
        return content
    }
}
