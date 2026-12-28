//
//  SwatchRing.swift
//  Strata
//

import SwiftUI

enum SwatchRing { case selected, highlighted, hover }

struct SwatchRingModifier: ViewModifier {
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

extension View {
    func swatchRing(_ ring: SwatchRing) -> some View {
        modifier(SwatchRingModifier(ring: ring))
    }
}
