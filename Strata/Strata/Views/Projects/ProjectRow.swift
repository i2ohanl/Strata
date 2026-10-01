//
//  ProjectRow.swift
//  Strata
//

import SwiftUI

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
