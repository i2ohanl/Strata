//
//  BlockList.swift
//  Strata
//

import SwiftUI

/// The drag is drawn here, not by the system, which would crop the preview to the 14pt handle
/// and let the block be dropped into other apps. Knows nothing of projects, so a note page can use it.
struct BlockList: View {
    let blocks: [Block]
    var actions: BlockEditActions
    @Binding var caretRequest: CaretRequest?
    /// Changing it takes focus off the current block, for when blocks change behind the fields' backs (undo).
    var releaseFocusToken = 0

    @State private var rowFrames: [UUID: CGRect] = [:]
    /// Gesture state resets itself when the drag ends or is cancelled, so nothing is left half-dragged.
    @GestureState private var drag: BlockDrag?

    @FocusState private var focusedID: UUID?
    /// Kept apart so the floating copy never competes with the block itself for focus.
    @FocusState private var copyFocusedID: UUID?

    private static let coordinateSpaceName = "BlockList"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                BlockRow(handleGesture: dragGesture(for: block)) {
                    ContentBlockView(
                        block: block, actions: actions, focus: focus,
                        onReturn: { pressReturn(in: block, head: $0, tail: $1) },
                        // From the block with focus, which isn't always this one: a held arrow key's repeats all arrive here.
                        onExit: { moveCaret(from: focusedID ?? block.id, $0) },
                        onBackspaceAtStart: { pressBackspace(in: focusedID ?? block.id, text: $0) },
                        onSlashCommand: { applySlashCommand($0, in: block, remaining: $1) })
                }
                .opacity(drag?.id == block.id ? .soft : nil)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(Self.coordinateSpaceName))
                } action: {
                    rowFrames[block.id] = $0
                }
                .padding(.top, index == 0 ? 0 : spacing(above: block, after: blocks[index - 1]))
            }

            clickToWriteArea
        }
        .coordinateSpace(.named(Self.coordinateSpaceName))
        .onChange(of: releaseFocusToken) { focusedID = nil }
        .slashMenuHost()
        // The line goes over the copy, which sits under the pointer and would hide it.
        .overlay(alignment: .topLeading) { floatingCopy }
        .overlay(alignment: .topLeading) { insertionLine }
    }

    private var focus: BlockFocus {
        BlockFocus(focused: $focusedID, caret: $caretRequest)
    }

    // MARK: - Writing

    private func pressReturn(in block: Block, head: String, tail: String) {
        if head.isEmpty, tail.isEmpty, block.type != .text {
            actions.changeType(block, .text)
            caretRequest = CaretRequest(id: block.id)
        } else if let id = actions.split(block, head, tail) {
            caretRequest = CaretRequest(id: id)
        }
    }

    private func applySlashCommand(_ command: SlashCommand, in block: Block, remaining: String) {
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
        if let target = previousBlockWithWords(before: index) {
            caretRequest = CaretRequest(id: target.id, place: .end)
        }
        return true
    }

    private func moveCaret(from id: UUID, _ exit: CaretExit) -> Bool {
        guard let index = blocks.firstIndex(where: { $0.id == id }) else { return false }
        let target: Block?
        let place: CaretRequest.Place
        switch exit {
        case let .up(x):
            target = previousBlockWithWords(before: index)
            place = .lastLine(x: x)
        case let .down(x):
            target = nextBlockWithWords(after: index)
            place = .firstLine(x: x)
        case .left:
            target = previousBlockWithWords(before: index)
            place = .end
        case .right:
            target = nextBlockWithWords(after: index)
            place = .offset(0)
        }
        guard let target else { return false }
        caretRequest = CaretRequest(id: target.id, place: place)
        return true
    }

    private func previousBlockWithWords(before index: Int) -> Block? {
        blocks[..<index].last { $0.editableText != nil }
    }

    private func nextBlockWithWords(after index: Int) -> Block? {
        blocks[(index + 1)...].first { $0.editableText != nil }
    }

    private var clickToWriteArea: some View {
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

    /// Headings open a section, so they get more room; consecutive todos read as one checklist.
    private func spacing(above block: Block, after previous: Block) -> CGFloat {
        if block.type == .header2 { return 14 }
        return block.type == .todo && previous.type == .todo ? 4 : 6
    }

    // MARK: - Dragging

    private func dragGesture(for block: Block) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.coordinateSpaceName))
            .updating($drag) { value, state, _ in
                state = BlockDrag(id: block.id, location: value.location, translation: value.translation)
            }
            .onEnded { value in
                guard let index = dropIndex(for: block.id, atY: value.location.y) else { return }
                let before = index < blocks.count ? blocks[index].id : nil
                withAnimation(.snappy) { actions.move(block.id, before) }
            }
    }

    private func dropIndex(for id: UUID, atY y: CGFloat) -> Int? {
        guard let from = blocks.firstIndex(where: { $0.id == id }) else { return nil }
        let index = blocks.firstIndex { block in
            guard let frame = rowFrames[block.id] else { return false }
            return y < frame.midY
        } ?? blocks.count
        return index == from || index == from + 1 ? nil : index
    }

    @ViewBuilder
    private var insertionLine: some View {
        if let drag, let index = dropIndex(for: drag.id, atY: drag.location.y),
           let y = insertionLineY(forIndex: index) {
            Capsule()
                .fill(.tint)
                .frame(height: 2)
                .padding(.leading, BlockGutter.width)
                .offset(y: y - 1)
                .allowsHitTesting(false)
        }
    }

    private func insertionLineY(forIndex index: Int) -> CGFloat? {
        let frames = blocks.compactMap { rowFrames[$0.id] }
        guard frames.count == blocks.count, let first = frames.first, let last = frames.last else {
            return nil
        }
        if index == 0 { return first.minY - 4 }
        if index >= frames.count { return last.maxY + 4 }
        return (frames[index - 1].maxY + frames[index].minY) / 2
    }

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
    let location: CGPoint
    let translation: CGSize
}
