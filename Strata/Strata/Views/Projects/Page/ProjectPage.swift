//
//  ProjectPage.swift
//  Strata
//

import SwiftUI

struct ProjectPage: View {
    @Environment(BlockStore.self) private var blocks

    let project: Block
    /// Off while a dialog is over the page, so Edit ▸ Undo and Redo reach the dialog's own fields.
    var allowsUndo = true
    var onSave: (_ title: String, _ color: ColorPalette, _ description: String) throws -> Void
    var onAddItem: () -> Void
    var onEditItem: (Block) -> Void
    /// Bumped when an event, task or cloud changed, which leaves the project's `children` as they were.
    var itemsRevision = 0
    var onDelete: () throws -> Void

    @State private var isConfirmingDelete = false
    @State private var isEditingHeader = false
    @State private var deleteError: String?
    @State private var contentBlocks: [Block] = []
    @State private var calendarBlocks: [Block] = []
    @State private var loadError: String?
    @State private var editError: String?
    @State private var caretRequest: CaretRequest?
    @State private var saveFlusher = TextSaveFlusher()
    @State private var releaseFocusToken = 0

    /// Shared by every project's page and kept across launches; what is drawn is clamped to the room there is.
    @AppStorage("upcomingRailWidth") private var railWidth: Double = 320

    private static let railMinWidth: Double = 260
    private static let contentMinWidth: Double = 360

    private static func allowedRailWidths(in total: Double) -> ClosedRange<Double> {
        railMinWidth...max(railMinWidth, total - contentMinWidth)
    }

    var body: some View {
        if case let .project(content) = project.payload {
            VStack(spacing: 0) {
                ProjectHeader(content: content, updatedAt: project.updatedAt,
                              isEditing: $isEditingHeader, onSave: onSave, onDelete: { isConfirmingDelete = true })
                Divider()
                GeometryReader { geometry in
                    let widths = Self.allowedRailWidths(in: geometry.size.width)
                    HStack(spacing: 0) {
                        contentSide
                        RailDivider(width: $railWidth, range: widths)
                            // Above the rail, so the right half of the grab area isn't under it.
                            .zIndex(1)
                        UpcomingRail(blocks: calendarBlocks, projectColor: content.color,
                                     onToggleTask: toggleDone, onSelect: onEditItem, onAdd: onAddItem)
                            .frame(width: min(max(railWidth, widths.lowerBound), widths.upperBound))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task(id: project.children) { loadContent() }
            .onChange(of: itemsRevision) { loadContent() }
            .environment(\.textSaveFlusher, saveFlusher)
            .focusedSceneValue(\.pageUndo, allowsUndo && !isEditingHeader ? pageUndo : nil)
            // A page is only undone from itself. Typing still waiting to be saved is stored first,
            // so it doesn't land in the next page's history.
            .onDisappear {
                saveFlusher.flush()
                blocks.journal.clear()
            }
            .alert("Delete “\(content.title)”?", isPresented: $isConfirmingDelete) {
                Button("Delete Project", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Everything in this project — its events, tasks, clouds and notes — will be deleted along with it.")
            }
            .alert("Couldn't delete project",
                   isPresented: Binding(get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteError ?? "")
            }
            .alert("Couldn't save that change",
                   isPresented: Binding(get: { editError != nil }, set: { if !$0 { editError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(editError ?? "")
            }
        }
    }

    // TODO: When the `note` page is built, move the block-editing actions
    // (`toggleDone` … `deleteBlock`, `move`, `insert`), their state
    // (`contentBlocks`, `editError`, `caretRequest`, `saveFlusher`,
    // `releaseFocusToken`) and the undo flow (`pageUndo`, `undoOrRedo`,
    // `performUndoStep`) out of this view into a model shared with `NotePage`. See
    // CLAUDE.md §6, "Planned refactor: shared page model".
    @ViewBuilder
    private var contentSide: some View {
        if let loadError {
            Text(loadError)
                .font(.callout)
                .foregroundStyle(.danger)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ProjectBlocksPane(
                blocks: contentBlocks,
                actions: BlockEditActions(
                    toggleTodo: toggleDone, setText: setText, move: move,
                    split: split, changeType: changeType, insert: insert,
                    merge: merge, delete: deleteBlock),
                caretRequest: $caretRequest, releaseFocusToken: releaseFocusToken)
        }
    }

    // MARK: - Undo

    private var pageUndo: PageUndo {
        PageUndo(canUndo: blocks.journal.canUndo, canRedo: blocks.journal.canRedo,
                 undo: { undoOrRedo { try blocks.undo() } },
                 redo: { undoOrRedo { try blocks.redo() } })
    }

    /// Pending typing is stored first so it is the edit that gets undone; focus is released so fields follow storage,
    /// then the undo runs on the next turn.
    private func undoOrRedo(_ step: @escaping () throws -> UndoOutcome?) {
        saveFlusher.flush()
        releaseFocusToken += 1
        DispatchQueue.main.async { performUndoStep(step) }
    }

    private func performUndoStep(_ step: () throws -> UndoOutcome?) {
        let shown = contentBlocks
        do {
            guard let outcome = try step() else { return }
            let current = outcome.rewrittenParents.first { $0.id == project.id } ?? project
            contentBlocks = try blocks.contentChildren(of: current)
            calendarBlocks = try blocks.calendarChildren(of: current)
            if let target = UndoCaretTarget.target(restoredIDs: outcome.restoredIDs, pageBefore: shown, pageAfter: contentBlocks) {
                caretRequest = CaretRequest(id: target.id, place: target.offset.map { .offset($0) } ?? .end)
            }
        } catch {
            editError = error.localizedDescription
        }
    }

    private func loadContent() {
        do {
            contentBlocks = try blocks.contentChildren(of: project)
            calendarBlocks = try blocks.calendarChildren(of: project)
            loadError = nil
        } catch {
            loadError = "Couldn't load this project's page: \(error.localizedDescription)"
        }
    }

    /// Writes first, then shows what was written, so the box never claims a state the database doesn't have.
    private func toggleDone(_ block: Block) {
        let done: Bool
        switch block.payload {
        case let .todo(content): done = content.done
        case let .task(_, content): done = content.done
        default: return
        }
        do {
            replaceOnPage(try blocks.setDone(id: block.id, done: !done))
        } catch {
            editError = error.localizedDescription
        }
    }

    /// A save can arrive after its block is gone (a field's last words flushed as Backspace joined it upward);
    /// those words are already in the other block, so there is nothing to report.
    private func setText(_ block: Block, _ text: String) {
        do {
            replaceOnPage(try blocks.setText(id: block.id, text: text))
        } catch BlockStoreError.notFound(block.id) where !contentBlocks.contains(where: { $0.id == block.id }) {
            return
        } catch {
            editError = error.localizedDescription
        }
    }

    private func changeType(_ block: Block, to type: BlockType) {
        do {
            replaceOnPage(try blocks.changeType(id: block.id, to: type))
        } catch {
            editError = error.localizedDescription
        }
    }

    private func split(_ block: Block, head: String, tail: String) -> UUID? {
        do {
            let (new, parent) = try blocks.split(block.id, head: head, tail: tail)
            contentBlocks = try blocks.contentChildren(of: parent)
            return new.id
        } catch {
            editError = error.localizedDescription
            return nil
        }
    }

    private func insert(_ payload: BlockPayload, after afterID: UUID?) -> UUID? {
        do {
            let (child, parent) = try blocks.insertChild(payload, inParent: project.id, after: afterID)
            contentBlocks = try blocks.contentChildren(of: parent)
            return child.id
        } catch {
            editError = error.localizedDescription
            return nil
        }
    }

    /// A held Backspace's repeats can name a block that is already gone; that press is dropped, not reported.
    private func merge(_ block: Block, text: String, into target: Block) -> Bool {
        guard isOnPage(block), isOnPage(target) else { return false }
        do {
            let (_, parent) = try blocks.merge(block.id, typedText: text, into: target.id)
            contentBlocks = try blocks.contentChildren(of: parent)
            return true
        } catch {
            editError = error.localizedDescription
            return false
        }
    }

    /// Dropped for a block that is already gone, as with `merge`.
    private func deleteBlock(_ block: Block) -> Bool {
        guard isOnPage(block) else { return false }
        do {
            let parent = try blocks.deleteChild(block.id)
            contentBlocks = try blocks.contentChildren(of: parent)
            return true
        } catch {
            editError = error.localizedDescription
            return false
        }
    }

    private func isOnPage(_ block: Block) -> Bool {
        contentBlocks.contains { $0.id == block.id }
    }

    private func replaceOnPage(_ block: Block) {
        if let index = contentBlocks.firstIndex(where: { $0.id == block.id }) {
            contentBlocks[index] = block
        }
        if let index = calendarBlocks.firstIndex(where: { $0.id == block.id }) {
            calendarBlocks[index] = block
        }
    }

    /// Reloads here rather than waiting for the `.task` on `children`, so rows move inside the drop's animation.
    private func move(_ id: UUID, before beforeID: UUID?) {
        do {
            let updated = try blocks.moveChild(id, before: beforeID, inParent: project.id)
            contentBlocks = try blocks.contentChildren(of: updated)
        } catch {
            editError = error.localizedDescription
        }
    }

    private func delete() {
        do {
            try onDelete()
        } catch {
            deleteError = error.localizedDescription
        }
    }
}

private struct RailDivider: View {
    @Binding var width: Double
    let range: ClosedRange<Double>

    @State private var startWidth: Double?

    var body: some View {
        Divider()
            .overlay {
                Color.clear
                    .frame(width: 9)
                    .contentShape(Rectangle())
                    .pointerStyle(.columnResize)
                    .gesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .global)
                            .onChanged { drag in
                                let start = startWidth ?? min(max(width, range.lowerBound), range.upperBound)
                                startWidth = start
                                // The rail is on the right, so dragging left widens it.
                                width = min(max(start - drag.translation.width, range.lowerBound), range.upperBound)
                            }
                            .onEnded { _ in startWidth = nil })
            }
    }
}

#if DEBUG
#Preview {
    let store = ProjectStore.previewThesis()
    return ProjectPage(project: store.projects[0], onSave: { _, _, _ in }, onAddItem: {}, onEditItem: { _ in }, onDelete: {})
        .environment(store.blocks)
        .frame(width: 900, height: 600)
}
#endif
