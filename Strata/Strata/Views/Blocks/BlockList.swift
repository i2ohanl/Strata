//
//  BlockList.swift
//  Strata
//

import SwiftUI

/// A parent's content blocks, top to bottom in `children` order, each in a
/// `BlockRow` so it can be dragged by its handle to a new place.
///
/// The drag is drawn here, not by the system: a full-width copy of the
/// block follows the pointer, the original dims in place, and a line shows
/// where it would land. (System drag-and-drop crops its preview to the view
/// the drag starts from — here the 14pt handle — and would also let the
/// block wander out to other apps as text.)
///
/// Releasing hands the move to `onMove` as "put this block before that one"
/// (or at the end, for `nil`); the list itself never reorders anything, so
/// what's on screen only changes once the parent has written it.
///
/// Knows nothing about projects, so a note's page can use it too.
struct BlockList: View {
    let blocks: [Block]
    var onToggleTodo: (Block) -> Void
    var onMove: (_ id: UUID, _ before: UUID?) -> Void

    /// Each row's frame in the list's own space: where the floating copy
    /// starts, and how a pointer position becomes a place in the list.
    @State private var rowFrames: [UUID: CGRect] = [:]
    /// The drag in progress, if any. Gesture state resets itself when the
    /// drag ends or is cancelled, so nothing can be left half-dragged.
    @GestureState private var drag: BlockDrag?

    private static let space = "BlockList"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                BlockRow(handleGesture: dragGesture(for: block)) {
                    ContentBlockView(block: block, onToggleTodo: { onToggleTodo(block) })
                }
                .opacity(drag?.id == block.id ? 0.35 : 1)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(Self.space))
                } action: {
                    rowFrames[block.id] = $0
                }
                .padding(.top, index == 0 ? 0 : spacing(above: block, after: blocks[index - 1]))
            }
        }
        .coordinateSpace(.named(Self.space))
        // The line goes over the copy: the copy sits under the pointer,
        // which is exactly where the line is, and would hide it.
        .overlay(alignment: .topLeading) { floatingCopy }
        .overlay(alignment: .topLeading) { insertionLine }
    }

    /// A run of todos reads as one checklist, so consecutive todos sit
    /// closer together than any other pair of blocks.
    private func spacing(above block: Block, after previous: Block) -> CGFloat {
        block.type == .todo && previous.type == .todo ? 4 : 12
    }

    // MARK: - Dragging

    private func dragGesture(for block: Block) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .updating($drag) { value, state, _ in
                state = BlockDrag(id: block.id, location: value.location, translation: value.translation)
            }
            .onEnded { value in
                guard let index = insertion(for: block.id, at: value.location.y) else { return }
                let before = index < blocks.count ? blocks[index].id : nil
                withAnimation(.snappy) { onMove(block.id, before) }
            }
    }

    /// The gap a release at `y` would fill — before the first row whose
    /// middle is below the pointer, else the end — or `nil` when that would
    /// leave the block where it is, directly above or below itself.
    private func insertion(for id: UUID, at y: CGFloat) -> Int? {
        guard let from = blocks.firstIndex(where: { $0.id == id }) else { return nil }
        let index = blocks.firstIndex { block in
            guard let frame = rowFrames[block.id] else { return false }
            return y < frame.midY
        } ?? blocks.count
        return index == from || index == from + 1 ? nil : index
    }

    /// A 2pt accent line in the gap the drop would fill.
    @ViewBuilder
    private var insertionLine: some View {
        if let drag, let index = insertion(for: drag.id, at: drag.location.y),
           let y = lineY(for: index) {
            Capsule()
                .fill(.tint)
                .frame(height: 2)
                .padding(.leading, BlockGutter.width)
                .offset(y: y - 1)
                .allowsHitTesting(false)
        }
    }

    private func lineY(for index: Int) -> CGFloat? {
        let frames = blocks.compactMap { rowFrames[$0.id] }
        guard frames.count == blocks.count, let first = frames.first, let last = frames.last else {
            return nil
        }
        if index == 0 { return first.minY - 4 }
        if index >= frames.count { return last.maxY + 4 }
        return (frames[index - 1].maxY + frames[index].minY) / 2
    }

    /// The block being dragged, at full width, moved up or down by however
    /// far the pointer has travelled since it picked the block up. It stays
    /// in its column — order is only vertical, and following the pointer
    /// sideways would crop it at the pane's edge.
    @ViewBuilder
    private var floatingCopy: some View {
        if let drag, let frame = rowFrames[drag.id],
           let block = blocks.first(where: { $0.id == drag.id }) {
            ContentBlockView(block: block, onToggleTodo: {})
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .frame(width: frame.width - BlockGutter.width, alignment: .leading)
                .background(.background, in: RoundedRectangle(cornerRadius: 6))
                .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
                .opacity(0.8)
                .offset(x: frame.minX + BlockGutter.width - 6,
                        y: frame.minY - 4 + drag.translation.height)
                .allowsHitTesting(false)
        }
    }
}

private struct BlockDrag: Equatable {
    let id: UUID
    /// The pointer, in the list's space.
    let location: CGPoint
    /// How far the pointer has moved since the drag began.
    let translation: CGSize
}
