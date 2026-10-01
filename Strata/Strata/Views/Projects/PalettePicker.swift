//
//  PalettePicker.swift
//  Strata
//

import SwiftUI

/// The swatch row shown in the colour popover.
struct PalettePicker: View {
    @Binding var selection: ProjectPalette
    var onPick: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ForEach(ProjectPalette.allCases, id: \.self) { swatch in
                Button {
                    selection = swatch
                    onPick()
                } label: {
                    Circle()
                        .fill(Color(swatch.assetName))
                        .frame(width: 28, height: 28)
                        .swatchRing(swatch == selection ? .selected : .hover)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(describing: swatch))
                .accessibilityAddTraits(swatch == selection ? .isSelected : [])
            }
        }
        .padding(14)
    }
}
