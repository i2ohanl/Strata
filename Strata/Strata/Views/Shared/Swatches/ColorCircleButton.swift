//
//  ColorCircleButton.swift
//  Strata
//

import SwiftUI

/// `shown` can differ from `selection` where the colour is inherited, not chosen.
struct ColorCircleButton: View {
    let shown: Color
    @Binding var selection: ColorPalette

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            Circle()
                .fill(shown)
                .overlay(Circle().strokeBorder(.outline))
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
