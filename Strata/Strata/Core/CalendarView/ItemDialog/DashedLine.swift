//
//  DashedLine.swift
//  Strata
//

import SwiftUI

/// The edge of a new item that has no time yet.
struct DashedLine: View {
    let color: Color

    var body: some View {
        Line().stroke(color.opacity(.strong), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            .frame(height: 2)
    }

    nonisolated private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}
