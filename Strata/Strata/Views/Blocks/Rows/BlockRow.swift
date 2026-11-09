//
//  BlockRow.swift
//  Strata
//

import SwiftUI

struct BlockRow<Content: View, HandleGesture: Gesture>: View {
    var handleGesture: HandleGesture
    @ViewBuilder var content: Content

    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: BlockGutter.spacing) {
            DragHandle(isVisible: isHovered)
                .gesture(handleGesture)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }
}

/// Drawn rather than an SF Symbol, whose wrong name fails only at runtime.
private struct DragHandle: View {
    private static let dot: CGFloat = 2.5
    private static let gap: CGFloat = 2

    var isVisible: Bool

    @State private var isHovered = false

    var body: some View {
        Grid(horizontalSpacing: Self.gap, verticalSpacing: Self.gap) {
            ForEach(0..<3, id: \.self) { _ in
                GridRow {
                    Circle().frame(width: Self.dot, height: Self.dot)
                    Circle().frame(width: Self.dot, height: Self.dot)
                }
            }
        }
        .foregroundStyle(isHovered ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tertiary))
        .frame(width: BlockGutter.handleWidth, height: 14)
        // A shape has no baseline, so centre it about 4pt above the first-baseline alignment,
        // the middle of a body line's lowercase letters.
        .alignmentGuide(.firstTextBaseline) { $0.height / 2 + 4 }
        .contentShape(Rectangle())
        .pointerStyle(.grabIdle)
        .opacity(isVisible ? 1 : 0)
        .onHover { isHovered = $0 }
        .help("Drag to move")
        .accessibilityHidden(true)
    }
}
