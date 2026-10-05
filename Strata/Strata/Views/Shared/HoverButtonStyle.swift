//
//  HoverButtonStyle.swift
//  Strata
//

import SwiftUI

/// A bordered button that lightens while the pointer is over it, the way
/// the system's own toolbar buttons do. The stock `.bordered` style gives
/// no hover feedback at all.
///
/// `prominent` draws the accent-filled variant used for the default action.
/// `fill` swaps the accent for another colour, with text that stays legible
/// on it.
struct HoverButtonStyle: ButtonStyle {
    var prominent = false
    var fill: Color?

    func makeBody(configuration: Configuration) -> some View {
        HoverButton(configuration: configuration, prominent: prominent, fill: fill)
    }

    private struct HoverButton: View {
        let configuration: Configuration
        let prominent: Bool
        let fill: Color?

        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        private let shape = RoundedRectangle(cornerRadius: 6)

        var body: some View {
            configuration.label
                .font(.body.weight(prominent ? .medium : .regular))
                .foregroundStyle(prominent ? AnyShapeStyle(fill?.onFill ?? .white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(minWidth: 60)
                .background(base, in: shape)
                // Hover lightens, press darkens — a flat tint over the base
                // so both variants shift by the same amount.
                .background(shape.fill(.white.opacity(isHovered ? 0.12 : 0)))
                .background(shape.fill(.black.opacity(configuration.isPressed ? 0.12 : 0)))
                .overlay(shape.strokeBorder(.black.opacity(prominent ? 0 : 0.15)))
                .opacity(isEnabled ? 1 : 0.5)
                .onHover { isHovered = $0 && isEnabled }
        }

        private var base: AnyShapeStyle {
            if prominent { return fill.map(AnyShapeStyle.init) ?? AnyShapeStyle(.tint) }
            return AnyShapeStyle(.quaternary.opacity(0.5))
        }
    }
}
