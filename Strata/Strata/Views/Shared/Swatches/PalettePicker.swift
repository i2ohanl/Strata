//
//  PalettePicker.swift
//  Strata
//

import SwiftUI

struct PalettePicker: View {
    @Binding var selection: ColorPalette
    var onPick: () -> Void

    private let columns = Array(repeating: GridItem(.fixed(28), spacing: 12), count: 7)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(ColorPalette.allCases, id: \.self) { swatch in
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
        .fixedSize()
        .padding(14)
    }
}
