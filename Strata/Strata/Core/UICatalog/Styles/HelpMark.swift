//
//  HelpMark.swift
//  Strata
//

import SwiftUI

/// A round "?" for explaining the interface around it. It has nothing to say yet, so VoiceOver skips it.
struct HelpMark: View {
    @State private var isHovered = false

    var body: some View {
        Image(systemName: "questionmark")
            .font(.body.weight(.medium))
            .frame(width: 28, height: 28)
            .background(.helpMark, in: Circle())
            .background(isHovered ? .hoverHighlight : .clear, in: Circle())
            .onHover { isHovered = $0 }
            .accessibilityHidden(true)
    }
}
