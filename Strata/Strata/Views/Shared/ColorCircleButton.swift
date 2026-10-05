//
//  ColorCircleButton.swift
//  Strata
//

import SwiftUI

/// The colour circle that opens the swatch popover. `shown` is what the
/// circle is filled with, which can differ from `selection` where the colour
/// is inherited and not chosen.
struct ColorCircleButton: View {
    let shown: Color
    @Binding var selection: ProjectPalette

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            Circle()
                .fill(shown)
                .overlay(Circle().strokeBorder(.black.opacity(0.15)))
                .frame(width: 28, height: 28)
                .swatchRing(.hover)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Colour")
        .popover(isPresented: $isPicking, arrowEdge: .bottom) {
            PalettePicker(selection: $selection) { isPicking = false }
        }
    }
}
