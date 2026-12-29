//
//  DialogMenuValue.swift
//  Strata
//

import SwiftUI

/// The chosen value of a field that opens a menu or a pop-out.
struct DialogMenuValue: View {
    let text: String
    var dotColor: Color?
    /// For a value that is inherited, not chosen.
    var isQuiet = false
    /// For a value that can't be changed.
    var isFixed = false

    var body: some View {
        HStack(spacing: 8) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 10, height: 10)
            }
            HStack(spacing: 6) {
                Text(text)
                    .foregroundStyle(isQuiet || isFixed ? .secondary : .primary)
                    .lineLimit(1)
                if !isFixed {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .contentShape(Rectangle())
    }
}
