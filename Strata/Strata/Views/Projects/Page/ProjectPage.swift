//
//  ProjectPage.swift
//  Strata
//

import SwiftUI

/// A project opened from the sidebar (§4, "Project surface"). The header —
/// title and description on the left, last-updated and delete on the right —
/// sits over a split body: the project's content blocks on the left, and on
/// the right its events, tasks and clouds in the upcoming rail.
///
/// There is no "created" date: §5 dropped `created_at`, and nothing else
/// stored can recover it.
struct ProjectPage: View {
    @Environment(BlockStore.self) private var blocks

    let project: Block
    /// Whether Edit ▸ Undo and Redo belong to this page. Off while a dialog
    /// is over it, so they reach the dialog's own fields instead.
    var allowsUndo = true
    var onEdit: () -> Void
    var onDelete: () throws -> Void

    @State private var isConfirmingDelete = false
    @State private var deleteError: String?
    @State private var contentBlocks: [Block] = []
    @State private var calendarBlocks: [Block] = []
    @State private var loadError: String?
    @State private var editError: String?
    /// A block for the caret to move into, set by the page after an undo.
    @State private var caretRequest: CaretRequest?
    @State private var saveFlusher = TextSaveFlusher()
    /// Bumped by each undo or redo, to take focus off the block fields first.
    @State private var releaseFocusToken = 0

    /// The rail's width as last dragged, shared by every project's page and
    /// kept across launches. What's drawn is clamped to the room there is.
    @AppStorage("upcomingRailWidth") private var railWidth: Double = 320

    private static let railMinWidth: Double = 260
    private static let contentMinWidth: Double = 360

    /// How wide the rail may be when the body is `total` points across: never
    /// narrower than its rows can take, and never squeezing the content side
    /// below its own minimum.
    private static func railWidths(in total: Double) -> ClosedRange<Double> {
        railMinWidth...max(railMinWidth, total - contentMinWidth)
    }

    var body: some View {
        if case let .project(content) = project.kind {
            VStack(spacing: 0) {
                header(content)
                Divider()
                GeometryReader { geometry in
                    let widths = Self.railWidths(in: geometry.size.width)
                    HStack(spacing: 0) {
                        contentSide
                        RailDivider(width: $railWidth, range: widths)
                            // Above the rail, so the right half of the
                            // grab area isn't under it.
                            .zIndex(1)
                        UpcomingRail(blocks: calendarBlocks, projectColor: content.color,
                                     onToggleTask: toggle)
                            .frame(width: min(max(railWidth, widths.lowerBound), widths.upperBound))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task(id: project.children) { loadContent() }
            .environment(\.textSaveFlusher, saveFlusher)
            .focusedSceneValue(\.pageUndo, allowsUndo ? pageUndo : nil)
            // The history is of this page's edits, and a page is only ever
            // undone from itself. Typing still waiting to be saved is
            // stored first, so it doesn't land in the next page's history.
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

    private func header(_ content: ProjectContent) -> some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(content.title)
                    .font(.largeTitle.weight(.semibold))
                    .textSelection(.enabled)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    description(content)
                    EditIconButton(action: onEdit)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 12) {
                Text("Updated \(project.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Button {
                    isConfirmingDelete = true
                } label: {
                    Label("Delete Project", systemImage: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(HoverButtonStyle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    /// The description, or a quiet prompt when there is none. The prompt is
    /// itself a way into the edit dialog.
    @ViewBuilder
    private func description(_ content: ProjectContent) -> some View {
        if let text = content.description {
            Text(text)
                .font(.title3)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        } else {
            Button(action: onEdit) {
                Text("Add project description")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var contentSide: some View {
        if let loadError {
            Text(loadError)
                .font(.callout)
                .foregroundStyle(.red)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ProjectBlocksPane(
                blocks: contentBlocks,
                actions: BlockEditActions(
                    toggleTodo: toggle, setText: setText, move: move,
                    split: split, changeType: changeType, insert: insert,
                    merge: merge, delete: deleteBlock),
                caretRequest: $caretRequest, releaseFocusToken: releaseFocusToken)
        }
    }

    // MARK: - Undo

    private var pageUndo: PageUndo {
        PageUndo(canUndo: blocks.journal.canUndo, canRedo: blocks.journal.canRedo,
                 undo: { reverse { try blocks.undo() } },
                 redo: { reverse { try blocks.redo() } })
    }

    /// Undoes or redoes one edit and shows the result.
    ///
    /// Words still waiting on a pause are stored first, so they are the edit
    /// that gets undone, not lost under it. Focus is taken off the blocks, so
    /// their fields follow what's stored — a field with the caret doesn't —
    /// and on the next turn the undo is made, the page is laid out again
    /// from the parent as the undo wrote it, and the caret goes where the
    /// edit was.
    private func reverse(_ step: @escaping () throws -> UndoOutcome?) {
        saveFlusher.flush()
        releaseFocusToken += 1
        DispatchQueue.main.async { apply(step) }
    }

    private func apply(_ step: () throws -> UndoOutcome?) {
        let shown = contentBlocks
        do {
            guard let outcome = try step() else { return }
            let current = outcome.parents.first { $0.id == project.id } ?? project
            contentBlocks = try blocks.contentChildren(of: current)
            calendarBlocks = try blocks.calendarChildren(of: current)
            if let target = UndoCaretTarget.choose(restored: outcome.restored, before: shown, after: contentBlocks) {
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

    /// Checks or unchecks a todo on the page or a task on the rail. Writes
    /// first, then shows what was written — so the box on screen never
    /// claims a state the database doesn't have.
    private func toggle(_ block: Block) {
        let done: Bool
        switch block.kind {
        case let .todo(content): done = content.done
        case let .task(_, content): done = content.done
        case .event, .cloud, .note, .text, .header2, .project: return
        }
        do {
            show(try blocks.setDone(id: block.id, done: !done))
        } catch {
            editError = error.localizedDescription
        }
    }

    /// Saves a block's words and swaps in the row as written. The field
    /// keeps its own draft while it has focus, so this doesn't disturb the
    /// caret.
    ///
    /// A save can arrive after its block is gone — a field's last words
    /// flushed as it leaves, when Backspace has just joined it onto the
    /// block above. Those words are already in that block, so there's
    /// nothing to report.
    private func setText(_ block: Block, _ text: String) {
        do {
            show(try blocks.setText(id: block.id, text: text))
        } catch BlockStoreError.notFound(block.id) where !contentBlocks.contains(where: { $0.id == block.id }) {
            return
        } catch {
            editError = error.localizedDescription
        }
    }

    private func changeType(_ block: Block, to type: BlockType) {
        do {
            show(try blocks.changeType(id: block.id, to: type))
        } catch {
            editError = error.localizedDescription
        }
    }

    /// Splits, then lays the page out again from the parent as written,
    /// the same way `move` does. Returns the new block for the caret.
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

    private func insert(_ kind: BlockKind, after afterID: UUID?) -> UUID? {
        do {
            let (child, parent) = try blocks.insertChild(kind, inParent: project.id, after: afterID)
            contentBlocks = try blocks.contentChildren(of: parent)
            return child.id
        } catch {
            editError = error.localizedDescription
            return nil
        }
    }

    /// A held Backspace's repeats can outrun the list: one can arrive
    /// carrying the blocks as they were a join or two ago, naming a block
    /// that's already gone. That press is dropped rather than reported —
    /// the block it meant has already been joined or deleted.
    private func merge(_ block: Block, text: String, into target: Block) -> Bool {
        guard isShown(block), isShown(target) else { return false }
        do {
            let (_, parent) = try blocks.merge(block.id, text: text, into: target.id)
            contentBlocks = try blocks.contentChildren(of: parent)
            return true
        } catch {
            editError = error.localizedDescription
            return false
        }
    }

    /// Dropped for a block that's already gone, as with `merge`.
    private func deleteBlock(_ block: Block) -> Bool {
        guard isShown(block) else { return false }
        do {
            let parent = try blocks.deleteChild(block.id)
            contentBlocks = try blocks.contentChildren(of: parent)
            return true
        } catch {
            editError = error.localizedDescription
            return false
        }
    }

    /// Whether a block is still on the page as last loaded. `contentBlocks`
    /// is state, so this is current even from an action a stale view holds.
    private func isShown(_ block: Block) -> Bool {
        contentBlocks.contains { $0.id == block.id }
    }

    /// Swaps in one block as written, where it already is.
    private func show(_ block: Block) {
        if let index = contentBlocks.firstIndex(where: { $0.id == block.id }) {
            contentBlocks[index] = block
        }
        if let index = calendarBlocks.firstIndex(where: { $0.id == block.id }) {
            calendarBlocks[index] = block
        }
    }

    /// Reorders, then reloads from what was written. The reload happens
    /// here rather than waiting for the `.task` on `children`, so the rows
    /// move inside the drop's animation.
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

/// The line between the content side and the rail, draggable to resize the
/// rail. The grab area is wider than the line so it's easy to catch.
private struct RailDivider: View {
    @Binding var width: Double
    let range: ClosedRange<Double>

    /// The rail's width when the drag began; the drag's translation is
    /// measured from there.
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

/// A borderless pencil that darkens under the pointer.
private struct EditIconButton: View {
    var action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "pencil")
                .foregroundStyle(isHovered ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .padding(4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("Edit project")
        .accessibilityLabel("Edit project")
    }
}

#Preview {
    let store = ProjectStore.previewThesis()
    return ProjectPage(project: store.projects[0], onEdit: {}, onDelete: {})
        .environment(store.blocks)
        .frame(width: 900, height: 600)
}
