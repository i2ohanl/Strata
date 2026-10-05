//
//  ProjectMenuField.swift
//  Strata
//

import SwiftUI

/// The item dialog's project menu: a field-style box showing a dot in the
/// project's colour and its name.
struct ProjectMenuField: View {
    let projects: [Block]
    @Binding var selection: UUID

    var body: some View {
        Menu {
            ForEach(projects) { project in
                if case let .project(content) = project.kind {
                    Button(content.title) { selection = project.id }
                }
            }
        } label: {
            HStack(spacing: 6) {
                if case let .project(content)? = projects.first(where: { $0.id == selection })?.kind {
                    Circle()
                        .fill(Color.project(stored: content.color))
                        .frame(width: 10, height: 10)
                    Text(content.title)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .fieldBox()
            .frame(width: 200)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Project")
    }
}
