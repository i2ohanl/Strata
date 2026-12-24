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
            HStack(spacing: 6) {
                if case let .project(content)? = projects.first(where: { $0.id == selection })?.payload {
                    Circle()
                        .fill(Color(stored: content.color))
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
            .frame(width: width)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Project")
    }
}
