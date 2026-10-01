//
//  LaterButton.swift
//  Strata
//

import SwiftUI

/// "Show later · 3" while collapsed; filled in, "Hide later", once open.
struct LaterButton: View {
    let count: Int
    let isExpanded: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(isExpanded ? "Hide later" : "Show later · \(count)")
                Spacer()
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
            }
            .fontWeight(.semibold)
            .foregroundStyle(isExpanded ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(isExpanded ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
            .overlay(Rectangle().strokeBorder(.primary, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
