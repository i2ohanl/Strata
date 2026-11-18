//
//  IconButtonStyle.swift
//  Strata
//

import SwiftUI

struct IconButtonStyle: ButtonStyle {
    /// Space between a body-size glyph and the hover square's edge; pad by minus this to align the glyph with text.
    static let glyphInset: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        IconButton(configuration: configuration)
    }

    private struct IconButton: View {
        let configuration: Configuration

        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        private let shape = RoundedRectangle(cornerRadius: 6)

        var body: some View {
            configuration.label
                .frame(width: 26, height: 26)
                .background(shape.fill(isHovered ? .hoverHighlight : .clear))
                .background(shape.fill(configuration.isPressed ? .pressShade : .clear))
                .contentShape(shape)
                .opacity(isEnabled ? nil : .medium)
                .onHover { isHovered = $0 && isEnabled }
                .pointerStyle(.link)
        }
    }
}
