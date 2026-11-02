//
//  BlockStoreUndoTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

/// Undo and redo through `BlockStore`, against blocks inside a project. Each
/// edit kind is undone and redone and the rows compared; nothing here
/// depends on what type a block is beyond how the edit was made.
@MainActor
struct BlockStoreUndoTests {
    private func text(_ words: String) -> BlockPayload { .text(TextContent(text: words)) }

    /// The project's content blocks as stored right now, in order.
    private func page(_ database: AppDatabase, _ projectID: UUID, _ store: ProjectStore) throws -> [Block] {
        let record = try database.dbQueue.read { db in
            try BlockRecord.fetchOne(db, key: projectID.uuidString)
        }
        return try store.blocks.contentChildren(of: try #require(record).block())
    }

    private func rowCount(_ database: AppDatabase) throws -> Int {
        try database.dbQueue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM blocks") } ?? 0
    }

    private func words(_ blocks: [Block]) -> [String] {
        blocks.map {
            switch $0.payload {
            case let .text(content): content.text
            case let .header2(content): content.text
            case let .todo(content): content.text
            case let .note(content): content.title
            default: "?"
            }
        }
    }

    @Test func undoingAnInsertRemovesTheBlockAndRedoBringsItBack() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (first, _) = try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        let (second, _) = try store.blocks.insertChild(text("B"), inParent: project.id, after: first.id)

        let undone = try #require(try store.blocks.undo())
        #expect(undone.restored.isEmpty)
        #expect(try page(database, project.id, store).map(\.id) == [first.id])
        #expect(store.projects == undone.parents)

        let redone = try #require(try store.blocks.redo())
        #expect(redone.restored == [second.id])
        let blocks = try page(database, project.id, store)
        #expect(blocks.map(\.id) == [first.id, second.id])
        #expect(words(blocks) == ["A", "B"])
    }

    @Test func undoingATextEditRestoresTheOldWordsWithAFreshUpdatedAt() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (block, _) = try store.blocks.insertChild(text("Before"), inParent: project.id, after: nil)
        let edited = try store.blocks.setText(id: block.id, text: "After")

        let undone = try #require(try store.blocks.undo())
        #expect(undone.restored == [block.id])
        let restored = try #require(try page(database, project.id, store).first)
        #expect(words([restored]) == ["Before"])
        #expect(restored.updatedAt >= edited.updatedAt)

        try store.blocks.redo()
        #expect(words(try page(database, project.id, store)) == ["After"])
    }

    /// Todo ticks and type changes are rows going back like any other edit.
    @Test func undoingATickAndATypeChange() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (todo, _) = try store.blocks.insertChild(.todo(TodoContent(text: "Read")), inParent: project.id, after: nil)

        try store.blocks.setDone(id: todo.id, done: true)
        try store.blocks.changeType(id: todo.id, to: .header2)
        #expect(try page(database, project.id, store).first?.payload == .header2(Header2Content(text: "Read")))

        try store.blocks.undo()
        #expect(try page(database, project.id, store).first?.payload == .todo(TodoContent(text: "Read", done: true)))

        try store.blocks.undo()
        #expect(try page(database, project.id, store).first?.payload == .todo(TodoContent(text: "Read", done: false)))

        try store.blocks.redo()
        try store.blocks.redo()
        #expect(try page(database, project.id, store).first?.payload == .header2(Header2Content(text: "Read")))
    }

    /// A deleted note comes back with everything inside it, in its old place
    /// among its siblings — and redo deletes it all again.
    @Test func undoingADeleteRestoresTheWholeSubtreeInPlace() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (before, _) = try store.blocks.insertChild(text("Before"), inParent: project.id, after: nil)
        let (note, _) = try store.blocks.insertChild(.note(NoteContent(title: "Note")), inParent: project.id, after: before.id)
        let (inside, _) = try store.blocks.insertChild(text("Inside"), inParent: note.id, after: nil)
        let (deeper, _) = try store.blocks.insertChild(.note(NoteContent(title: "Deeper")), inParent: note.id, after: inside.id)
        let (deepest, _) = try store.blocks.insertChild(text("Deepest"), inParent: deeper.id, after: nil)
        let (after, _) = try store.blocks.insertChild(text("After"), inParent: project.id, after: note.id)
        let rowsBefore = try rowCount(database)

        try store.blocks.deleteChild(note.id)
        #expect(try page(database, project.id, store).map(\.id) == [before.id, after.id])

        let undone = try #require(try store.blocks.undo())
        #expect(Set(undone.restored) == [note.id, inside.id, deeper.id, deepest.id])
        #expect(try page(database, project.id, store).map(\.id) == [before.id, note.id, after.id])
        let restoredNote = try page(database, project.id, store)[1]
        #expect(try store.blocks.contentChildren(of: restoredNote).map(\.id) == [inside.id, deeper.id])
        let deeperBlock = try #require(try store.blocks.contentChildren(of: restoredNote).last)
        #expect(try store.blocks.contentChildren(of: deeperBlock).map(\.id) == [deepest.id])
        #expect(try rowCount(database) == rowsBefore)

        try store.blocks.redo()
        #expect(try page(database, project.id, store).map(\.id) == [before.id, after.id])
        #expect(try rowCount(database) == rowsBefore - 4)
    }

    @Test func undoingAMergeSeparatesTheTwoBlocksAgain() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (heading, _) = try store.blocks.insertChild(.header2(Header2Content(text: "Meth")), inParent: project.id, after: nil)
        let (todo, _) = try store.blocks.insertChild(.todo(TodoContent(text: "od")), inParent: project.id, after: heading.id)
        try store.blocks.merge(todo.id, text: "od", into: heading.id)
        #expect(words(try page(database, project.id, store)) == ["Method"])

        try store.blocks.undo()

        let blocks = try page(database, project.id, store)
        #expect(blocks.map(\.id) == [heading.id, todo.id])
        #expect(words(blocks) == ["Meth", "od"])
        #expect(blocks[1].payload == .todo(TodoContent(text: "od")))

        try store.blocks.redo()
        #expect(words(try page(database, project.id, store)) == ["Method"])
    }

    @Test func undoingASplitJoinsTheWordsBack() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (block, _) = try store.blocks.insertChild(text("Hello world"), inParent: project.id, after: nil)
        let (tail, _) = try store.blocks.split(block.id, head: "Hello", tail: " world")
        #expect(words(try page(database, project.id, store)) == ["Hello", " world"])

        try store.blocks.undo()

        let blocks = try page(database, project.id, store)
        #expect(blocks.map(\.id) == [block.id])
        #expect(words(blocks) == ["Hello world"])

        let redone = try #require(try store.blocks.redo())
        #expect(Set(redone.restored) == [block.id, tail.id])
        #expect(words(try page(database, project.id, store)) == ["Hello", " world"])
    }

    @Test func undoingAMoveRestoresTheOrder() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (a, _) = try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        let (b, _) = try store.blocks.insertChild(text("B"), inParent: project.id, after: a.id)
        let (c, _) = try store.blocks.insertChild(text("C"), inParent: project.id, after: b.id)
        try store.blocks.moveChild(c.id, before: a.id, inParent: project.id)
        #expect(try page(database, project.id, store).map(\.id) == [c.id, a.id, b.id])

        let undone = try #require(try store.blocks.undo())
        #expect(undone.restored.isEmpty)
        #expect(try page(database, project.id, store).map(\.id) == [a.id, b.id, c.id])

        try store.blocks.redo()
        #expect(try page(database, project.id, store).map(\.id) == [c.id, a.id, b.id])
    }

    /// Edits are undone newest first, whatever kinds they were.
    @Test func mixedEditsUndoInReverseOrder() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (a, _) = try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        try store.blocks.setText(id: a.id, text: "A1")
        let (b, _) = try store.blocks.insertChild(text("B"), inParent: project.id, after: a.id)
        try store.blocks.deleteChild(a.id)
        #expect(words(try page(database, project.id, store)) == ["B"])

        try store.blocks.undo()
        #expect(words(try page(database, project.id, store)) == ["A1", "B"])
        try store.blocks.undo()
        #expect(words(try page(database, project.id, store)) == ["A1"])
        try store.blocks.undo()
        #expect(words(try page(database, project.id, store)) == ["A"])
        try store.blocks.undo()
        #expect(try page(database, project.id, store).isEmpty)
        #expect(try store.blocks.undo() == nil)

        while try store.blocks.redo() != nil {}
        #expect(words(try page(database, project.id, store)) == ["B"])
        #expect(try page(database, project.id, store).map(\.id) == [b.id])
    }

    @Test func nothingToUndoOrRedoDoesNothing() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        #expect(try store.blocks.undo() == nil)
        #expect(try store.blocks.redo() == nil)
    }

    @Test func aNewEditAfterAnUndoEndsTheRedo() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        try store.blocks.undo()
        #expect(store.blocks.journal.canRedo)

        try store.blocks.insertChild(text("B"), inParent: project.id, after: nil)

        #expect(!store.blocks.journal.canRedo)
        #expect(try store.blocks.redo() == nil)
        #expect(words(try page(database, project.id, store)) == ["B"])
    }

    /// An edit that ended up changing nothing leaves nothing to undo.
    @Test func editsThatChangeNothingAreNotJournaled() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let todo = Block(ownerID: ownerID, parentID: project.id,
                         payload: .todo(TodoContent(text: "Read")), updatedAt: Date())
        project.children = [todo.id]
        try database.dbQueue.write { db in
            try BlockRecord(todo).insert(db)
            try BlockRecord(project).update(db)
        }

        try store.blocks.changeType(id: todo.id, to: .todo)
        try store.blocks.moveChild(todo.id, before: todo.id, inParent: project.id)

        #expect(!store.blocks.journal.canUndo)
    }

    /// Only the parent's `children` is put back. A project renamed after the
    /// edit keeps its new name through the undo.
    @Test func undoLeavesTheParentsOtherFieldsAlone() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        try store.updateProject(id: project.id, title: "Dissertation", color: .coral, description: "")

        let undone = try #require(try store.blocks.undo())

        let parent = try #require(undone.parents.first)
        #expect(parent.children.isEmpty)
        guard case let .project(content) = parent.payload else {
            Issue.record("the parent should still be a project")
            return
        }
        #expect(content.title == "Dissertation")
        #expect(content.color == ColorPalette.coral.hex)
        #expect(store.projects == [parent])
    }

    /// If the parent has gone, the undo is refused whole: nothing changes
    /// and the edit stays in the journal.
    @Test func undoWithAMissingParentWritesNothing() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let (a, _) = try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        try store.blocks.deleteChild(a.id)
        try database.dbQueue.write { db in try db.deleteSubtree(rootedAt: project.id) }

        #expect(throws: BlockStoreError.notFound(project.id)) {
            try store.blocks.undo()
        }

        #expect(store.blocks.journal.canUndo)
        #expect(try rowCount(database) == 0)
    }

    @Test func deletingAProjectClearsTheJournal() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        try store.blocks.insertChild(text("A"), inParent: project.id, after: nil)
        try store.blocks.insertChild(text("B"), inParent: project.id, after: nil)
        try store.blocks.undo()
        #expect(store.blocks.journal.canUndo)
        #expect(store.blocks.journal.canRedo)

        try store.deleteProject(id: project.id)

        #expect(!store.blocks.journal.canUndo)
        #expect(!store.blocks.journal.canRedo)
    }
}
