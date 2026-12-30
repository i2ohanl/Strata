//
//  PalettePicker.swift
//  Strata
//

import SwiftUI

struct PalettePicker: View {
    @Binding var selection: ColorPalette
    /// Lets the arrows move a highlight, Return or Space pick it and Escape close.
    var takesKeyboard = false
    /// Off while the colour shown isn't in the palette, so none looks chosen.
    var marksSelection = true
    var onClose: () -> Void

    @State private var highlighted: ColorPalette?
    @FocusState private var isFocused: Bool

    private static let columnCount = 7
    private let columns = Array(repeating: GridItem(.fixed(28), spacing: 12), count: columnCount)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(ColorPalette.allCases, id: \.self) { swatch in
                Button {
                    pick(swatch)
                } label: {
                    Circle()
                        .fill(Color(swatch.assetName))
                        .frame(width: 28, height: 28)
                        .swatchRing(ring(for: swatch))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(describing: swatch))
                .accessibilityAddTraits(swatch == marked ? .isSelected : [])
            }
        }
        .fixedSize()
        .padding(14)
        .focusable(takesKeyboard)
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(phases: [.down, .repeat], action: handleKey)
        .onAppear { isFocused = takesKeyboard }
    }

    private var marked: ColorPalette? { marksSelection ? selection : nil }

    private func ring(for swatch: ColorPalette) -> SwatchRing {
        if swatch == marked { return .selected }
        return swatch == highlighted ? .highlighted : .hover
    }

    private func pick(_ swatch: ColorPalette) {
        selection = swatch
        onClose()
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        guard takesKeyboard else { return .ignored }
        switch press.key {
        case .leftArrow: moveHighlight(.left)
        case .rightArrow: moveHighlight(.right)
        case .upArrow: moveHighlight(.up)
        case .downArrow: moveHighlight(.down)
        case .return, .space:
            if let swatch = highlighted ?? marked { pick(swatch) } else { onClose() }
        case .escape: onClose()
        default: return .ignored
        }
        return .handled
    }

    private func moveHighlight(_ move: SwatchGrid.Move) {
        let swatches = ColorPalette.allCases
        let grid = SwatchGrid(count: swatches.count, columns: Self.columnCount)
        guard let current = highlighted ?? marked, let index = swatches.firstIndex(of: current) else {
            highlighted = swatches.first
            return
        }
        highlighted = swatches[grid.index(from: index, moving: move)]
    }
}

private enum SwatchRing { case selected, highlighted, hover }

private struct SwatchRingModifier: ViewModifier {
    let ring: SwatchRing
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if ring != .hover || isHovered {
                    Circle()
                        .strokeBorder(style, lineWidth: 2)
                        .padding(-3)
                }
            }
            .onHover { isHovered = $0 }
    }

    private var style: AnyShapeStyle {
        switch ring {
        case .selected: AnyShapeStyle(.primary)
        case .highlighted: AnyShapeStyle(.tint)
        case .hover: AnyShapeStyle(.secondary)
        }
    }
}

private extension View {
    func swatchRing(_ ring: SwatchRing) -> some View {
        modifier(SwatchRingModifier(ring: ring))
    }
}
