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
/// Releasing hands the move to `actions.move` as "put this block before that one"
/// (or at the end, for `nil`); the list itself never reorders anything, so
/// what's on screen only changes once the parent has written it.
///
/// It also owns focus as it moves between blocks from the keyboard. Return
/// splits a block at the caret into two of the same type, so a list of
/// todos keeps growing as todos; on an empty heading or todo it instead
/// turns that block into text, which is how a run of them ends. Backspace
/// at the start of a block joins it onto the one above. The arrow keys
/// carry the caret from block to block, skipping notes, which have no
/// words to put it in. A slash-menu choice turns an empty block into the
/// chosen type, or adds one below a block with words. Clicking the space
/// below the last block starts typing at the end.
///
/// Knows nothing about projects, so a note's page can use it too.
struct BlockList: View {
    let blocks: [Block]
    var actions: BlockEditActions
    /// A block the caret should move into, once its field is on screen. The
    /// list asks for it itself as the keyboard moves between blocks; the
    /// owner can too, for a change it made — an undo putting a block back.
    @Binding var caretRequest: CaretRequest?
    /// Changing this takes focus off whichever block has it, so its field
    /// follows what's stored again — for when the blocks are about to be
    /// changed behind the fields' backs, as an undo does.
    var releaseFocusToken = 0

    /// Each row's frame in the list's own space: where the floating copy
    /// starts, and how a pointer position becomes a place in the list.
    @State private var rowFrames: [UUID: CGRect] = [:]
    /// The drag in progress, if any. Gesture state resets itself when the
    /// drag ends or is cancelled, so nothing can be left half-dragged.
    @GestureState private var drag: BlockDrag?

    /// The block whose field has the caret.
    @FocusState private var focusedID: UUID?
    /// The floating copy's focus, kept apart so the copy of a block never
    /// competes with the block itself for it.
    @FocusState private var copyFocusedID: UUID?

    private static let space = "BlockList"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                BlockRow(handleGesture: dragGesture(for: block)) {
                    ContentBlockView(
                        block: block, actions: actions, focus: focus,
                        onReturn: { pressReturn(in: block, head: $0, tail: $1) },
                        // From the block with focus, which isn't always this
                        // one: a held arrow key's repeats all arrive here.
                        onExit: { moveCaret(from: focusedID ?? block.id, $0) },
                        onBackspaceAtStart: { pressBackspace(in: focusedID ?? block.id, text: $0) },
                        onSlashCommand: { run($0, in: block, remaining: $1) })
                }
                .opacity(drag?.id == block.id ? .soft : nil)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(Self.space))
                } action: {
                    rowFrames[block.id] = $0
                }
                .padding(.top, index == 0 ? 0 : spacing(above: block, after: blocks[index - 1]))
            }

            tail
        }
        .coordinateSpace(.named(Self.space))
        .onChange(of: releaseFocusToken) { focusedID = nil }
        .slashMenuHost()
        // The line goes over the copy: the copy sits under the pointer,
        // which is exactly where the line is, and would hide it.
        .overlay(alignment: .topLeading) { floatingCopy }
        .overlay(alignment: .topLeading) { insertionLine }
    }

    private var focus: BlockFocus {
        BlockFocus(focused: $focusedID, caret: $caretRequest)
    }

    // MARK: - Writing

    /// Return with the caret in `block`. An empty heading or todo becomes
    /// text in place — the end of a run of them. Otherwise the block splits
    /// at the caret, and the caret moves to the start of the new block.
    private func pressReturn(in block: Block, head: String, tail: String) {
        if head.isEmpty, tail.isEmpty, block.type != .text {
            actions.changeType(block, .text)
            caretRequest = CaretRequest(id: block.id)
        } else if let id = actions.split(block, head, tail) {
            caretRequest = CaretRequest(id: id)
        }
    }

    /// A slash-menu choice in `block`, whose words without the "/…" are
    /// `remaining`. With nothing left, the block itself becomes the chosen
    /// type; with words left, they stay, and a new block of that type goes
    /// directly below. Either way the caret goes to the chosen block.
    private func run(_ command: SlashCommand, in block: Block, remaining: String) {
        actions.setText(block, remaining)
        if remaining.isEmpty {
            if block.type != command.emptyPayload.type {
                actions.changeType(block, command.emptyPayload.type)
            }
            caretRequest = CaretRequest(id: block.id)
        } else if let id = actions.insert(command.emptyPayload, block.id) {
            caretRequest = CaretRequest(id: id)
        }
    }

    /// Backspace at the start of block `id`, whose words are `text`. With a
    /// worded block directly above, the two join, the caret at the seam.
    /// With a note or nothing directly above there's nothing to join onto:
    /// an empty block is still deleted, and the caret goes to the nearest
    /// worded block above; a block with words stays as it is.
    private func pressBackspace(in id: UUID, text: String) -> Bool {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return false }
        let block = blocks[index]
        let above = index > 0 ? blocks[index - 1] : nil

        if let above, let aboveText = above.editableText {
            guard actions.merge(block, text, above) else { return false }
            caretRequest = CaretRequest(id: above.id, place: .offset(aboveText.count))
            return true
        }
        guard text.isEmpty, actions.delete(block) else { return false }
        if let target = worded(before: index) {
            caretRequest = CaretRequest(id: target.id, place: .end)
        }
        return true
    }

    /// An arrow key leaving block `id`: to the nearest worded block that way,
    /// if there is one — otherwise the key is the field's to handle.
    private func moveCaret(from id: UUID, _ exit: CaretExit) -> Bool {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return false }
        let target: Block?
        let place: CaretRequest.Place
        switch exit {
        case let .up(x):
            target = worded(before: index)
            place = .lastLine(x: x)
        case let .down(x):
            target = worded(after: index)
            place = .firstLine(x: x)
        case .left:
            target = worded(before: index)
            place = .end
        case .right:
            target = worded(after: index)
            place = .offset(0)
        }
        guard let target else { return false }
        caretRequest = CaretRequest(id: target.id, place: place)
        return true
    }

    private func worded(before index: Int) -> Block? {
        blocks[..<index].last { $0.editableText != nil }
    }

    private func worded(after index: Int) -> Block? {
        blocks[(index + 1)...].first { $0.editableText != nil }
    }

    /// The space below the last block. A click there puts the caret at the
    /// end of the page: into the last block if it's empty text already,
    /// else into a new, empty text block — so clicking twice doesn't leave
    /// a trail of empty blocks behind.
    private var tail: some View {
        Color.clear
            .frame(maxWidth: .infinity, minHeight: 120)
            .contentShape(Rectangle())
            .overlay(alignment: .topLeading) {
                if blocks.isEmpty {
                    Text("Click to start writing")
                        .foregroundStyle(.tertiary)
                        .padding(.top, 12)
                        .padding(.leading, BlockGutter.width)
                        .allowsHitTesting(false)
                }
            }
            .onTapGesture(perform: writeAtEnd)
    }

    private func writeAtEnd() {
        if let last = blocks.last, last.payload == .text(TextContent(text: "")) {
            caretRequest = CaretRequest(id: last.id)
        } else if let id = actions.insert(.text(TextContent(text: "")), nil) {
            caretRequest = CaretRequest(id: id)
        }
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
                withAnimation(.snappy) { actions.move(block.id, before) }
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
            ContentBlockView(block: block, actions: .none,
                             focus: BlockFocus(focused: $copyFocusedID, caret: .constant(nil)),
                             onReturn: { _, _ in }, onExit: { _ in false },
                             onBackspaceAtStart: { _ in false },
                             onSlashCommand: { _, _ in })
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .frame(width: frame.width - BlockGutter.width, alignment: .leading)
                .background(.background, in: RoundedRectangle(cornerRadius: 6))
                .shadow(color: .dropShadow, radius: 8, y: 3)
                .opacity(.strong)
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
