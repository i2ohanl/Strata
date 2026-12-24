//
//  HoverButtonStyle.swift
//  Strata
//

import SwiftUI

struct HoverButtonStyle: ButtonStyle {
    var prominent = false
    var fill: Color?
    var shape = RoundedRectangle(cornerRadius: 6)

    func makeBody(configuration: Configuration) -> some View {
        HoverButton(configuration: configuration, prominent: prominent, fill: fill, shape: shape)
    }

    private struct HoverButton: View {
        let configuration: Configuration
        let prominent: Bool
        let fill: Color?
        let shape: RoundedRectangle

        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.body.weight(prominent ? .medium : .regular))
                .foregroundStyle(prominent ? AnyShapeStyle(fill?.onFill ?? .onDarkFill) : AnyShapeStyle(.primary))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(minWidth: 60)
                .background(base, in: shape)
                .background(shape.fill(isHovered ? .hoverHighlight : .clear))
                .background(shape.fill(configuration.isPressed ? .pressShade : .clear))
                .overlay(shape.strokeBorder(prominent ? .clear : .outline))
                .opacity(isEnabled ? nil : .medium)
                .onHover { isHovered = $0 && isEnabled }
        }

        private var base: AnyShapeStyle {
            if prominent { return fill.map(AnyShapeStyle.init) ?? AnyShapeStyle(.tint) }
            return .fieldFill
        }
    }
}
