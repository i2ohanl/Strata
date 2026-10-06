//
//  ProjectColorBar.swift
//  Strata
//

import SwiftUI

/// The project's colour as a thin bar beside its title. Clicking it opens the
/// same swatch popover the colour circle does.
struct ProjectColorBar: View {
    let color: ProjectPalette
    var onPick: (ProjectPalette) -> Void

    @State private var isPicking = false
    @State private var isHovered = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(color.assetName))
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.black.opacity(0.15)))
                .frame(width: 9, height: 34)
                .opacity(isHovered ? 0.8 : 1)
                // A wider grab area than the bar itself.
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .pointerStyle(.link)
        .help("Change colour")
        .accessibilityLabel("Colour")
        .popover(isPresented: $isPicking, arrowEdge: .bottom) {
            PalettePicker(selection: Binding(get: { color }, set: onPick)) { isPicking = false }
        }
    }
}
