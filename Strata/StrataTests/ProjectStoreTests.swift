//
//  ProjectStoreTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

@MainActor
struct ProjectStoreTests {

    @Test func startsEmpty() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.load()
        #expect(store.projects.isEmpty)
    }

    @Test func createAppendsAndPersists() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)

        let created = try store.createProject(title: "Side project", color: .mint, description: "")

        #expect(store.projects == [created])
        #expect(created.parentID == nil)
        #expect(created.ownerID == (try database.ownerID()))

        // A fresh store over the same file sees the same row.
        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects == [created])
    }

    @Test func storesTheSwatchHexAndTrimsInput() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())

        let created = try store.createProject(
            title: "  Thesis  ", color: .coral, description: "  ")

        #expect(created.kind == .project(ProjectContent(title: "Thesis", color: "#ff7480", description: nil)))
    }

    @Test func listsInInsertionOrder() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())

        try store.createProject(title: "Zebra", color: .mint, description: "")
        try store.createProject(title: "Apple", color: .mint, description: "")
        try store.createProject(title: "Mango", color: .mint, description: "")
        try store.load()

        #expect(store.projects.map(\.type) == [.project, .project, .project])
        #expect(titles(store) == ["Zebra", "Apple", "Mango"])
    }

    /// Only live, unarchived, top-level projects belong in the sidebar.
    @Test func hidesDeletedArchivedAndNonProjectRows() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()

        try store.createProject(title: "Visible", color: .mint, description: "")

        try database.dbQueue.write { db in
            var deleted = Block(ownerID: ownerID,
                                kind: .project(ProjectContent(title: "Deleted")),
                                updatedAt: Date())
            deleted.deletedAt = Date()
            try BlockRecord(deleted).insert(db)

            var archived = Block(ownerID: ownerID,
                                 kind: .project(ProjectContent(title: "Archived")),
                                 updatedAt: Date())
            archived.archivedAt = Date()
            try BlockRecord(archived).insert(db)

            try BlockRecord(Block(ownerID: ownerID,
                                  kind: .note(NoteContent(title: "Not a project")),
                                  updatedAt: Date())).insert(db)
        }

        try store.load()
        #expect(titles(store) == ["Visible"])
    }

    @Test func updateRewritesContentAndPersists() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let created = try store.createProject(title: "Thesis", color: .mint, description: "Draft")

        let updated = try store.updateProject(
            id: created.id, title: "  Thesis v2 ", color: .coral, description: "  ")

        #expect(updated.kind == .project(ProjectContent(title: "Thesis v2", color: "#ff7480", description: nil)))
        #expect(updated.updatedAt >= created.updatedAt)
        #expect(store.projects == [updated])

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects == [updated])
    }

    @Test func updateOfUnknownProjectThrows() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let id = UUID()
        #expect(throws: ProjectStoreError.notFound(id)) {
            try store.updateProject(id: id, title: "x", color: .mint, description: "")
        }
    }

    /// §5 invariant 3: the whole subtree is tombstoned, at every depth, and
    /// nothing outside it is touched.
    @Test func deleteSoftDeletesTheWholeSubtree() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()

        let doomed = try store.createProject(title: "Doomed", color: .mint, description: "")
        let kept = try store.createProject(title: "Kept", color: .mint, description: "")

        let note = Block(ownerID: ownerID, parentID: doomed.id,
                         kind: .note(NoteContent(title: "Child")), updatedAt: Date())
        let text = Block(ownerID: ownerID, parentID: note.id,
                         kind: .text(TextContent(text: "Grandchild")), updatedAt: Date())
        let keptNote = Block(ownerID: ownerID, parentID: kept.id,
                             kind: .note(NoteContent(title: "Other child")), updatedAt: Date())
        try database.dbQueue.write { db in
            for block in [note, text, keptNote] { try BlockRecord(block).insert(db) }
        }

        try store.deleteProject(id: doomed.id)

        #expect(store.projects == [kept])

        let deletedIDs = try database.dbQueue.read { db in
            try String.fetchAll(db, sql: "SELECT id FROM blocks WHERE deleted_at IS NOT NULL")
        }
        #expect(Set(deletedIDs) == Set([doomed.id, note.id, text.id].map(\.uuidString)))

        // Soft, not hard: every row is still there.
        let rowCount = try database.dbQueue.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM blocks")
        }
        #expect(rowCount == 5)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects == [kept])
    }

    /// The page lists a project's direct content children in `children`
    /// order, not row order — and nothing that isn't a live, unarchived
    /// content block, nor anything nested deeper.
    @Test func contentBlocksFollowChildrenOrderAndSkipTheRest() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        func child(_ kind: BlockKind) -> Block {
            Block(ownerID: ownerID, parentID: project.id, kind: kind, updatedAt: Date())
        }
        let heading = child(.header2(Header2Content(text: "Heading")))
        let text = child(.text(TextContent(text: "Text")))
        let note = child(.note(NoteContent(title: "Note")))
        let todo = child(.todo(TodoContent(text: "Todo")))
        let event = child(.event(
            .unplaced(startDate: CalendarDate(year: 2026, month: 9, day: 26)!, durationMinutes: 30),
            EventContent(title: "Event")))
        var deleted = child(.text(TextContent(text: "Deleted")))
        deleted.deletedAt = Date()
        var archived = child(.text(TextContent(text: "Archived")))
        archived.archivedAt = Date()
        let nested = Block(ownerID: ownerID, parentID: note.id,
                           kind: .text(TextContent(text: "Inside the note")), updatedAt: Date())

        // Inserted in one order, listed in another.
        project.children = [todo, deleted, heading, event, archived, note, text].map(\.id)
        try database.dbQueue.write { db in
            for block in [heading, text, note, todo, event, deleted, archived, nested] {
                try BlockRecord(block).insert(db)
            }
            try BlockRecord(project).update(db)
        }

        #expect(try store.contentBlocks(of: project).map(\.id) == [todo, heading, note, text].map(\.id))
    }

    /// Toggling writes `done` and a fresh `updated_at` to the todo's row,
    /// and leaves the project's row alone.
    @Test func setTodoDoneTogglesAndPersists() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let todo = Block(ownerID: ownerID, parentID: project.id,
                         kind: .todo(TodoContent(text: "Book library room")),
                         updatedAt: Date(timeIntervalSince1970: 1))
        project.children = [todo.id]
        try database.dbQueue.write { db in
            try BlockRecord(todo).insert(db)
            try BlockRecord(project).update(db)
        }

        let checked = try store.setTodoDone(id: todo.id, done: true)
        #expect(checked.kind == .todo(TodoContent(text: "Book library room", done: true)))
        #expect(checked.updatedAt > todo.updatedAt)
        #expect(try store.contentBlocks(of: project) == [checked])

        let unchecked = try store.setTodoDone(id: todo.id, done: false)
        #expect(unchecked.kind == .todo(TodoContent(text: "Book library room", done: false)))
        #expect(try store.contentBlocks(of: project) == [unchecked])

        let projectUpdatedAt = try database.dbQueue.read { db in
            try BlockRecord.fetchOne(db, key: project.id.uuidString)?.block().updatedAt
        }
        #expect(projectUpdatedAt == project.updatedAt)
    }

    @Test func setTodoDoneRejectsMissingAndNonTodoBlocks() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let missing = UUID()
        #expect(throws: ProjectStoreError.notFound(missing)) {
            try store.setTodoDone(id: missing, done: true)
        }
        #expect(throws: ProjectStoreError.notATodo(project.id)) {
            try store.setTodoDone(id: project.id, done: true)
        }
    }

    /// Moving is by sibling id, so blocks the page doesn't show (here an
    /// event) keep their place; the parent's row and `projects` both update,
    /// and nothing else's row is touched.
    @Test func moveChildReordersChildrenAroundHiddenSiblings() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        func text(_ value: String) -> Block {
            Block(ownerID: ownerID, parentID: project.id,
                  kind: .text(TextContent(text: value)), updatedAt: Date(timeIntervalSince1970: 1))
        }
        let a = text("A"), b = text("B"), c = text("C")
        let event = Block(ownerID: ownerID, parentID: project.id,
                          kind: .event(.unplaced(startDate: CalendarDate(year: 2026, month: 9, day: 26)!,
                                                 durationMinutes: 30),
                                       EventContent(title: "Event")),
                          updatedAt: Date(timeIntervalSince1970: 1))
        project.children = [a.id, event.id, b.id, c.id]
        try database.dbQueue.write { db in
            for block in [a, event, b, c] { try BlockRecord(block).insert(db) }
            try BlockRecord(project).update(db)
        }
        try store.load()

        // C to the top.
        var moved = try store.moveChild(c.id, before: a.id, inParent: project.id)
        #expect(moved.children == [c.id, a.id, event.id, b.id])
        #expect(moved.updatedAt > Date(timeIntervalSince1970: 1))
        #expect(store.projects == [moved])
        #expect(try store.contentBlocks(of: moved).map(\.id) == [c.id, a.id, b.id])

        // A to the end.
        moved = try store.moveChild(a.id, before: nil, inParent: project.id)
        #expect(moved.children == [c.id, event.id, b.id, a.id])

        // Before itself: nothing to do.
        #expect(try store.moveChild(b.id, before: b.id, inParent: project.id).children == moved.children)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects.first?.children == [c.id, event.id, b.id, a.id])

        let childStamps = try database.dbQueue.read { db in
            try Int64.fetchAll(db, sql: "SELECT updated_at FROM blocks WHERE parent_id = ?",
                               arguments: [project.id.uuidString])
        }
        #expect(childStamps == [1000, 1000, 1000, 1000])
    }

    @Test func moveChildRejectsBlocksOutsideTheParent() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let child = Block(ownerID: ownerID, parentID: project.id,
                          kind: .text(TextContent(text: "A")), updatedAt: Date())
        project.children = [child.id]
        try database.dbQueue.write { db in
            try BlockRecord(child).insert(db)
            try BlockRecord(project).update(db)
        }

        let stranger = UUID()
        #expect(throws: ProjectStoreError.notAChild(stranger, parent: project.id)) {
            try store.moveChild(stranger, before: nil, inParent: project.id)
        }
        #expect(throws: ProjectStoreError.notAChild(stranger, parent: project.id)) {
            try store.moveChild(child.id, before: stranger, inParent: project.id)
        }
        let missing = UUID()
        #expect(throws: ProjectStoreError.notFound(missing)) {
            try store.moveChild(child.id, before: nil, inParent: missing)
        }
    }

    private func titles(_ store: ProjectStore) -> [String] {
        store.projects.compactMap {
            if case let .project(content) = $0.kind { content.title } else { nil }
        }
    }
}

struct ProjectPaletteTests {

    @Test func hasTheSevenSwatchesInPickerOrder() {
        #expect(ProjectPalette.allCases.map(\.hex) ==
                ["#84e3c8", "#a8e6cf", "#dcedc1", "#ffd3b6", "#ffaaa5", "#ff8b94", "#ff7480"])
        #expect(ProjectPalette.defaultProject.hex == "#84e3c8")
    }

    @Test func looksUpStoredHexCaseInsensitively() {
        #expect(ProjectPalette(hex: "#FF7480") == .coral)
        #expect(ProjectPalette(hex: "#123456") == nil)
    }
}
