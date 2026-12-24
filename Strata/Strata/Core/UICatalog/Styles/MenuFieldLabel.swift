//
//  MenuFieldLabel.swift
//  Strata
//

import SwiftUI

    struct MenuFieldLabel: View {
    let text: String
    var dotColor: Color?

    var body: some View {
        HStack(spacing: 6) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 10, height: 10)
            }
            Text(text)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.up.chevron.down")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .fieldBox()
        .contentShape(Rectangle())
    }
}
