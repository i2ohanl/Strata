//
//  BlockRow.swift
//  Strata
//

import SwiftUI

/// The frame every content block sits in, whatever its type: a drag handle
/// in the left gutter that shows while the pointer is over the row, then the
/// block itself. Editing affordances shared by all block types belong here,
/// so the per-type views only draw their own content.
///
/// The row doesn't know what a drag *does* — the list that owns it passes
/// the gesture in, and the handle is simply where it attaches.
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

/// The strip left of every block that holds its handle.
enum BlockGutter {
    static let handleWidth: CGFloat = 14
    static let spacing: CGFloat = 4

    /// How far the gutter pushes content right. A list pulls its leading
    /// padding in by this much, so block text lines up with everything else
    /// on the page and the handle hangs in the margin.
    static var width: CGFloat { handleWidth + spacing }
}

/// Six dots (⋮⋮), drawn rather than taken from SF Symbols so there's no
/// symbol name to get wrong — a missing one fails only at runtime. Always
/// laid out, so the row doesn't shift when it appears — only hidden.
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
        // A shape has no baseline of its own, so the row's first-baseline
        // alignment would sit it on the text's baseline. This centres it
        // about 4pt above instead — middle of a body line's lowercase letters.
        .alignmentGuide(.firstTextBaseline) { $0.height / 2 + 4 }
        .contentShape(Rectangle())
        .pointerStyle(.grabIdle)
        .opacity(isVisible ? 1 : 0)
        .onHover { isHovered = $0 }
        .help("Drag to move")
        .accessibilityHidden(true)
    }
}
