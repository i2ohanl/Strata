//
//  SwatchRing.swift
//  Strata
//

import SwiftUI

/// The ring drawn just outside a colour swatch. `.selected` is always on;
/// `.hover` is the same ring, fainter, and only while the pointer is over it.
enum SwatchRing { case selected, hover }

struct SwatchRingModifier: ViewModifier {
    let ring: SwatchRing
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if ring == .selected || isHovered {
                    Circle()
                        .strokeBorder(ring == .selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary),
                                      lineWidth: 2)
                        .padding(-3)
                }
            }
            .onHover { isHovered = $0 }
    }
}

extension View {
    func swatchRing(_ ring: SwatchRing) -> some View {
        modifier(SwatchRingModifier(ring: ring))
    }
}
