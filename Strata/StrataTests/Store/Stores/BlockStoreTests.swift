//
//  BlockStoreTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

/// Block operations, run against blocks inside a project — the project is
/// just a convenient parent, and the project list shows the parent-row
/// announcements landing.
@MainActor
struct BlockStoreTests {

    /// The page lists a project's direct content children in `children`
    /// order, not row order — and nothing that isn't a live, unarchived
    /// content block, nor anything nested deeper.
    @Test func contentChildrenFollowChildrenOrderAndSkipTheRest() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        func child(_ payload: BlockPayload) -> Block {
            Block(ownerID: ownerID, parentID: project.id, payload: payload, updatedAt: Date())
        }
        let heading = child(.header2(Header2Content(text: "Heading")))
        let text = child(.text(TextContent(text: "Text")))
        let note = child(.note(NoteContent(title: "Note")))
        let todo = child(.todo(TodoContent(text: "Todo")))
        let event = child(.event(
            .unplaced(startDate: CalendarDate(year: 2026, month: 9, day: 26)!, durationMinutes: 30),
            EventContent(title: "Event")))
        var archived = child(.text(TextContent(text: "Archived")))
        archived.archivedAt = Date()
        let nested = Block(ownerID: ownerID, parentID: note.id,
                           payload: .text(TextContent(text: "Inside the note")), updatedAt: Date())

        // Inserted in one order, listed in another.
        project.children = [todo, heading, event, archived, note, text].map(\.id)
        try database.dbQueue.write { db in
            for block in [heading, text, note, todo, event, archived, nested] {
                try BlockRecord(block).insert(db)
            }
            try BlockRecord(project).update(db)
        }

        #expect(try store.blocks.contentChildren(of: project).map(\.id) == [todo, heading, note, text].map(\.id))
    }

    /// Toggling writes `done` and a fresh `updated_at` to the todo's row,
    /// and leaves the project's row alone.
    @Test func setDoneTogglesATodoAndPersists() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let todo = Block(ownerID: ownerID, parentID: project.id,
                         payload: .todo(TodoContent(text: "Book library room")),
                         updatedAt: Date(timeIntervalSince1970: 1))
        project.children = [todo.id]
        try database.dbQueue.write { db in
            try BlockRecord(todo).insert(db)
            try BlockRecord(project).update(db)
        }

        let checked = try store.blocks.setDone(id: todo.id, done: true)
        #expect(checked.payload == .todo(TodoContent(text: "Book library room", done: true)))
        #expect(checked.updatedAt > todo.updatedAt)
        #expect(try store.blocks.contentChildren(of: project) == [checked])

        let unchecked = try store.blocks.setDone(id: todo.id, done: false)
        #expect(unchecked.payload == .todo(TodoContent(text: "Book library room", done: false)))
        #expect(try store.blocks.contentChildren(of: project) == [unchecked])

        let projectUpdatedAt = try database.dbQueue.read { db in
            try BlockRecord.fetchOne(db, key: project.id.uuidString)?.block().updatedAt
        }
        #expect(projectUpdatedAt == project.updatedAt)
    }

    /// A task's box writes `done` the same way, keeping its time.
    @Test func setDoneTogglesATask() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let time = TaskTime.unplaced(date: CalendarDate("2026-10-02")!)
        let task = Block(ownerID: ownerID, parentID: project.id,
                         payload: .task(time, TaskContent(title: "Ch. 1 draft")),
                         updatedAt: Date(timeIntervalSince1970: 1))
        project.children = [task.id]
        try database.dbQueue.write { db in
            try BlockRecord(task).insert(db)
            try BlockRecord(project).update(db)
        }

        let checked = try store.blocks.setDone(id: task.id, done: true)
        #expect(checked.payload == .task(time, TaskContent(title: "Ch. 1 draft", done: true)))
        #expect(try store.blocks.calendarChildren(of: project) == [checked])
    }

    /// The rail's read: live, unarchived events, tasks and clouds directly
    /// inside the parent, in `children` order — no content blocks.
    @Test func calendarChildrenListOnlyLiveCalendarBlocks() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let zone = TimeZoneID("Australia/Melbourne")!
        let day = CalendarDate("2026-09-28")!

        func child(_ payload: BlockPayload) -> Block {
            Block(ownerID: ownerID, parentID: project.id, payload: payload, updatedAt: Date())
        }
        let task = child(.task(.unplaced(date: day), TaskContent(title: "Task")))
        let cloud = child(.cloud(
            CloudTime(startDate: day, startTime: ClockTime("13:00")!,
                      endDate: day, endTime: ClockTime("17:00")!, timezone: zone),
            CloudContent(title: "Cloud")))
        let event = child(.event(.unplaced(startDate: day, durationMinutes: 30), EventContent(title: "Event")))
        let todo = child(.todo(TodoContent(text: "Todo")))
        var archived = child(.task(.unplaced(date: day), TaskContent(title: "Archived")))
        archived.archivedAt = Date()

        project.children = [cloud, todo, event, archived, task].map(\.id)
        try database.dbQueue.write { db in
            for block in [task, cloud, event, todo, archived] { try BlockRecord(block).insert(db) }
            try BlockRecord(project).update(db)
        }

        #expect(try store.blocks.calendarChildren(of: project).map(\.id) == [cloud, event, task].map(\.id))
    }

    @Test func setDoneRejectsMissingBlocksAndTypesWithoutDone() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let missing = UUID()
        #expect(throws: BlockStoreError.notFound(missing)) {
            try store.blocks.setDone(id: missing, done: true)
        }
        #expect(throws: BlockStoreError.hasNoDoneState(project.id)) {
            try store.blocks.setDone(id: project.id, done: true)
        }
    }

    /// Text, headings and todos all take new words, stored untrimmed — an
    /// empty string included — with a todo keeping its `done`. The
    /// project's row is left alone.
    @Test func setTextRewritesEachTextBearingTypeAndPersists() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        func child(_ payload: BlockPayload) -> Block {
            Block(ownerID: ownerID, parentID: project.id, payload: payload,
                  updatedAt: Date(timeIntervalSince1970: 1))
        }
        let heading = child(.header2(Header2Content(text: "Heading")))
        let text = child(.text(TextContent(text: "Text")))
        let todo = child(.todo(TodoContent(text: "Todo", done: true)))
        project.children = [heading, text, todo].map(\.id)
        try database.dbQueue.write { db in
            for block in [heading, text, todo] { try BlockRecord(block).insert(db) }
            try BlockRecord(project).update(db)
        }

        let newHeading = try store.blocks.setText(id: heading.id, text: "Method ")
        let newText = try store.blocks.setText(id: text.id, text: "")
        let newTodo = try store.blocks.setText(id: todo.id, text: "Line one\nline two")

        #expect(newHeading.payload == .header2(Header2Content(text: "Method ")))
        #expect(newText.payload == .text(TextContent(text: "")))
        #expect(newTodo.payload == .todo(TodoContent(text: "Line one\nline two", done: true)))
        #expect(newHeading.updatedAt > heading.updatedAt)
        #expect(try store.blocks.contentChildren(of: project) == [newHeading, newText, newTodo])

        let projectUpdatedAt = try database.dbQueue.read { db in
            try BlockRecord.fetchOne(db, key: project.id.uuidString)?.block().updatedAt
        }
        #expect(projectUpdatedAt == project.updatedAt)
    }

    @Test func setTextRejectsMissingAndTextlessBlocks() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let missing = UUID()
        #expect(throws: BlockStoreError.notFound(missing)) {
            try store.blocks.setText(id: missing, text: "x")
        }
        #expect(throws: BlockStoreError.hasNoText(project.id)) {
            try store.blocks.setText(id: project.id, text: "x")
        }
    }

    /// Moving is by sibling id, so blocks the page doesn't show (here an
    /// event) keep their place; the parent's row and the project list's copy of it both update,
    /// and nothing else's row is touched.
    @Test func moveChildReordersChildrenAroundHiddenSiblings() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        func text(_ value: String) -> Block {
            Block(ownerID: ownerID, parentID: project.id,
                  payload: .text(TextContent(text: value)), updatedAt: Date(timeIntervalSince1970: 1))
        }
        let a = text("A"), b = text("B"), c = text("C")
        let event = Block(ownerID: ownerID, parentID: project.id,
                          payload: .event(.unplaced(startDate: CalendarDate(year: 2026, month: 9, day: 26)!,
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
        var moved = try store.blocks.moveChild(c.id, before: a.id, inParent: project.id)
        #expect(moved.children == [c.id, a.id, event.id, b.id])
        #expect(moved.updatedAt > Date(timeIntervalSince1970: 1))
        #expect(store.projects == [moved])
        #expect(try store.blocks.contentChildren(of: moved).map(\.id) == [c.id, a.id, b.id])

        // A to the end.
        moved = try store.blocks.moveChild(a.id, before: nil, inParent: project.id)
        #expect(moved.children == [c.id, event.id, b.id, a.id])

        // Before itself: nothing to do.
        #expect(try store.blocks.moveChild(b.id, before: b.id, inParent: project.id).children == moved.children)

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
                          payload: .text(TextContent(text: "A")), updatedAt: Date())
        project.children = [child.id]
        try database.dbQueue.write { db in
            try BlockRecord(child).insert(db)
            try BlockRecord(project).update(db)
        }

        let stranger = UUID()
        #expect(throws: BlockStoreError.notAChild(stranger, parent: project.id)) {
            try store.blocks.moveChild(stranger, before: nil, inParent: project.id)
        }
        #expect(throws: BlockStoreError.notAChild(stranger, parent: project.id)) {
            try store.blocks.moveChild(child.id, before: stranger, inParent: project.id)
        }
        let missing = UUID()
        #expect(throws: BlockStoreError.notFound(missing)) {
            try store.blocks.moveChild(child.id, before: nil, inParent: missing)
        }
    }

    /// A new block goes in after the sibling asked for, or at the end, with
    /// its `parent_id` and the parent's `children` written together.
    @Test func insertChildPlacesTheBlockAndLinksBothWays() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (first, _) = try store.blocks.insertChild(.text(TextContent(text: "A")), inParent: project.id, after: nil)
        let (last, _) = try store.blocks.insertChild(.todo(TodoContent(text: "C")), inParent: project.id, after: nil)
        let (middle, parent) = try store.blocks.insertChild(.header2(Header2Content(text: "B")),
                                                            inParent: project.id, after: first.id)

        #expect(parent.children == [first.id, middle.id, last.id])
        #expect(middle.parentID == project.id)
        #expect(middle.ownerID == (try database.ownerID()))
        #expect(store.projects == [parent])
        #expect(try store.blocks.contentChildren(of: parent).map(\.payload) == [
            .text(TextContent(text: "A")),
            .header2(Header2Content(text: "B")),
            .todo(TodoContent(text: "C")),
        ])

        #expect(throws: BlockStoreError.notAChild(project.id, parent: project.id)) {
            try store.blocks.insertChild(.text(TextContent(text: "")), inParent: project.id, after: project.id)
        }
    }

    /// Return mid-line: the block keeps the head, a new block of the same
    /// type gets the tail, directly after it. A todo split from a done one
    /// starts unchecked.
    @Test func splitKeepsTheTypeAndPutsTheTailNext() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (todo, _) = try store.blocks.insertChild(.todo(TodoContent(text: "Buy milk and eggs", done: true)),
                                                     inParent: project.id, after: nil)
        let (after, _) = try store.blocks.insertChild(.text(TextContent(text: "After")), inParent: project.id, after: nil)

        let (new, parent) = try store.blocks.split(todo.id, head: "Buy milk", tail: " and eggs")

        #expect(parent.children == [todo.id, new.id, after.id])
        #expect(new.parentID == project.id)
        #expect(try store.blocks.contentChildren(of: parent).map(\.payload) == [
            .todo(TodoContent(text: "Buy milk", done: true)),
            .todo(TodoContent(text: " and eggs", done: false)),
            .text(TextContent(text: "After")),
        ])
        #expect(store.projects == [parent])

        #expect(throws: BlockStoreError.hasNoParent(project.id)) {
            try store.blocks.split(project.id, head: "", tail: "")
        }
    }

    /// Return in a header: the header keeps the head, and the block after it
    /// is a text, not another header.
    @Test func splitOfAHeaderMakesText() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (header, _) = try store.blocks.insertChild(.header2(Header2Content(text: "Method notes")),
                                                       inParent: project.id, after: nil)
        let (_, parent) = try store.blocks.split(header.id, head: "Method", tail: " notes")

        #expect(try store.blocks.contentChildren(of: parent).map(\.payload) == [
            .header2(Header2Content(text: "Method")),
            .text(TextContent(text: " notes")),
        ])
    }

    /// Worded blocks change type in place, keeping words, id and position.
    @Test func changeTypeKeepsWordsAndPlace() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        var project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (todo, _) = try store.blocks.insertChild(.todo(TodoContent(text: "Words", done: true)),
                                                     inParent: project.id, after: nil)
        project = store.projects[0]

        let heading = try store.blocks.changeType(id: todo.id, to: .header2)
        #expect(heading.id == todo.id)
        #expect(heading.payload == .header2(Header2Content(text: "Words")))

        let backToTodo = try store.blocks.changeType(id: todo.id, to: .todo)
        #expect(backToTodo.payload == .todo(TodoContent(text: "Words", done: false)))
        #expect(try store.blocks.contentChildren(of: project) == [backToTodo])

        #expect(throws: BlockStoreError.typeHasNoText(.note)) {
            try store.blocks.changeType(id: todo.id, to: .note)
        }
        #expect(throws: BlockStoreError.hasNoText(project.id)) {
            try store.blocks.changeType(id: project.id, to: .text)
        }
    }

    /// Backspace at the start: the words as typed go onto the target, the
    /// block's row is deleted, and it leaves the parent's `children` — all
    /// visible in one read.
    @Test func mergeJoinsWordsAndDeletes() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (heading, _) = try store.blocks.insertChild(.header2(Header2Content(text: "Meth")),
                                                        inParent: project.id, after: nil)
        let (todo, _) = try store.blocks.insertChild(.todo(TodoContent(text: "stale")),
                                                     inParent: project.id, after: nil)

        let (target, parent) = try store.blocks.merge(todo.id, text: "od", into: heading.id)

        #expect(target.payload == .header2(Header2Content(text: "Method")))
        #expect(parent.children == [heading.id])
        #expect(store.projects == [parent])
        #expect(try store.blocks.contentChildren(of: parent) == [target])

        let row = try database.dbQueue.read { db in
            try BlockRecord.fetchOne(db, key: todo.id.uuidString)
        }
        #expect(row == nil)

        #expect(throws: BlockStoreError.notFound(todo.id)) {
            try store.blocks.merge(todo.id, text: "", into: heading.id)
        }
    }

    /// Deleting takes the block out of `children` and removes its row along
    /// with everything inside it, at any depth — and nothing else.
    @Test func deleteChildRemovesTheSubtree() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (note, _) = try store.blocks.insertChild(.note(NoteContent(title: "Note")), inParent: project.id, after: nil)
        let (inside, _) = try store.blocks.insertChild(.text(TextContent(text: "Inside")), inParent: note.id, after: nil)
        let (deeper, _) = try store.blocks.insertChild(.note(NoteContent(title: "Deeper")), inParent: note.id, after: inside.id)
        let (deepest, _) = try store.blocks.insertChild(.text(TextContent(text: "Deepest")), inParent: deeper.id, after: nil)
        let (kept, _) = try store.blocks.insertChild(.text(TextContent(text: "Kept")), inParent: project.id, after: nil)

        let parent = try store.blocks.deleteChild(note.id)

        #expect(parent.children == [kept.id])
        #expect(store.projects == [parent])
        let remaining = try database.dbQueue.read { db in
            try String.fetchAll(db, sql: "SELECT id FROM blocks")
        }
        #expect(Set(remaining) == [project.id.uuidString, kept.id.uuidString])
        for gone in [note, inside, deeper, deepest] {
            #expect(throws: BlockStoreError.notFound(gone.id)) {
                try store.blocks.deleteChild(gone.id)
            }
        }
    }

    /// A row tombstoned back when deletes were soft would otherwise block
    /// its parent's removal through the foreign key; it goes with the rest.
    @Test func deleteChildAlsoRemovesOldTombstonesInside() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")

        let (note, _) = try store.blocks.insertChild(.note(NoteContent(title: "Note")), inParent: project.id, after: nil)
        var old = Block(ownerID: ownerID, parentID: note.id,
                        payload: .text(TextContent(text: "Old")), updatedAt: Date())
        old.deletedAt = Date()
        try database.dbQueue.write { db in try BlockRecord(old).insert(db) }

        try store.blocks.deleteChild(note.id)

        let remaining = try database.dbQueue.read { db in
            try String.fetchAll(db, sql: "SELECT id FROM blocks")
        }
        #expect(remaining == [project.id.uuidString])
    }

    /// A calendar block made from the create-item popup is a child like any
    /// other: appended to the project's `children`, found by the rail's
    /// query, and taken back out by undo.
    @Test func aCreatedCalendarBlockIsAChildAndUndoRemovesIt() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        let task = BlockPayload.task(.unplaced(date: CalendarDate(year: 2026, month: 10, day: 6)!),
                                  TaskContent(title: "Email ethics office"))

        let (created, parent) = try store.blocks.insertChild(task, inParent: project.id, after: nil)

        #expect(created.parentID == project.id)
        #expect(parent.children == [created.id])
        #expect(try store.blocks.calendarChildren(of: parent).map(\.id) == [created.id])
        #expect(try store.blocks.contentChildren(of: parent).isEmpty)

        let outcome = try store.blocks.undo()
        let reverted = try #require(outcome?.parents.first)
        #expect(reverted.children.isEmpty)
        #expect(try store.blocks.calendarChildren(of: reverted).isEmpty)
    }

    private func cloud(_ title: String, _ day: Int, _ start: Int, _ end: Int) -> BlockPayload {
        let date = CalendarDate(year: 2026, month: 10, day: day)!
        let time = CloudTime(startDate: date, startTime: ClockTime(hour: start, minute: 0)!,
                             endDate: date, endTime: ClockTime(hour: end, minute: 0)!,
                             timezone: .current)
        return .cloud(time, CloudContent(title: title))
    }

    /// §4: no two clouds may overlap — even across projects — but touching
    /// bands and other days are fine, and a refused cloud writes nothing.
    @Test func aCloudOverlappingAnotherCloudIsRefused() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let one = try store.createProject(title: "One", color: .mint, description: "")
        let two = try store.createProject(title: "Two", color: .peach, description: "")
        try store.blocks.insertChild(cloud("Study", 6, 9, 12), inParent: one.id, after: nil)

        #expect(throws: BlockStoreError.cloudOverlaps(title: "Study")) {
            try store.blocks.insertChild(cloud("Cooking", 6, 11, 13), inParent: two.id, after: nil)
        }
        #expect(try store.blocks.calendarChildren(of: store.projects.first { $0.id == two.id }!).isEmpty)

        try store.blocks.insertChild(cloud("Next", 6, 12, 14), inParent: two.id, after: nil)
        try store.blocks.insertChild(cloud("Other day", 7, 9, 12), inParent: two.id, after: nil)
    }

    // MARK: - Updating calendar items

    /// A project's events, tasks and clouds, read through the project as the
    /// store now holds it — its `children` change as items are added.
    private func stored(_ store: ProjectStore, _ project: Block) throws -> [Block] {
        let current = try #require(store.projects.first { $0.id == project.id })
        return try store.blocks.calendarChildren(of: current)
    }

    private func task(_ title: String, done: Bool = false) -> BlockPayload {
        .task(.unplaced(date: CalendarDate(year: 2026, month: 10, day: 6)!),
              TaskContent(title: title, done: done))
    }

    /// An edit replaces the item's time and content in place: same id, same
    /// place in the parent, and a task stays ticked.
    @Test func updatingACalendarItemRewritesItInPlace() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let project = try store.createProject(title: "One", color: .mint, description: "")
        let first = try store.blocks.insertChild(task("Email"), inParent: project.id, after: nil).child
        let second = try store.blocks.insertChild(task("Call"), inParent: project.id, after: first.id).child
        try store.blocks.setDone(id: first.id, done: true)

        let written = try store.blocks.updateCalendarItem(id: first.id, to: task("Email ethics office"))

        #expect(written.id == first.id)
        #expect(written.payload == task("Email ethics office", done: true))
        let parent = try stored(store, project)
        #expect(parent.map(\.id) == [first.id, second.id])
        #expect(parent[0].payload == task("Email ethics office", done: true))
    }

    @Test func updatingACalendarItemCanBeUndone() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let project = try store.createProject(title: "One", color: .mint, description: "")
        let block = try store.blocks.insertChild(task("Email"), inParent: project.id, after: nil).child

        try store.blocks.updateCalendarItem(id: block.id, to: task("Changed"))
        try store.blocks.undo()

        #expect(try stored(store, project).first?.payload == task("Email"))
    }

    @Test func updatingToAnotherTypeOrAContentBlockIsRefused() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let project = try store.createProject(title: "One", color: .mint, description: "")
        let block = try store.blocks.insertChild(task("Email"), inParent: project.id, after: nil).child
        let text = try store.blocks.insertChild(.text(TextContent(text: "Hi")), inParent: project.id, after: nil).child

        #expect(throws: BlockStoreError.notEditable(block.id)) {
            try store.blocks.updateCalendarItem(id: block.id, to: cloud("Study", 6, 9, 12))
        }
        #expect(throws: BlockStoreError.notEditable(text.id)) {
            try store.blocks.updateCalendarItem(id: text.id, to: .text(TextContent(text: "Bye")))
        }
    }

    /// A cloud may be resized over its own old span, but not over another cloud.
    @Test func editingACloudIgnoresItselfButNotOtherClouds() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let project = try store.createProject(title: "One", color: .mint, description: "")
        let study = try store.blocks.insertChild(cloud("Study", 6, 9, 12), inParent: project.id, after: nil).child
        try store.blocks.insertChild(cloud("Cooking", 6, 14, 16), inParent: project.id, after: nil)

        try store.blocks.updateCalendarItem(id: study.id, to: cloud("Study", 6, 10, 13))
        #expect(throws: BlockStoreError.cloudOverlaps(title: "Cooking")) {
            try store.blocks.updateCalendarItem(id: study.id, to: cloud("Study", 6, 10, 15))
        }
        #expect(try stored(store, project).first { $0.id == study.id }?.payload
                == cloud("Study", 6, 10, 13))
    }
}
