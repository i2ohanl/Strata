//
//  Hatching.swift
//  Strata
//

import SwiftUI

/// Diagonal lines, ////, filling whatever space they're given.
struct Hatching: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 6
            var path = Path()
            var x = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += spacing
            }
            context.stroke(path, with: .color(color), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}
