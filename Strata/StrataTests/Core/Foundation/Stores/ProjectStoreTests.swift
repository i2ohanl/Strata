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
        #expect(created.parentID == store.defaultAreaID)
        #expect(created.ownerID == (try database.ownerID()))

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects == [created])
    }

    @Test func createAndDeleteKeepOtherProjectsChildrenInStep() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)

        let first = try store.createProject(title: "First", color: .mint, description: "")
        let second = try store.createProject(title: "Second", color: .mint, description: "")
        #expect(try areaChildren(store) == [first.id, second.id])

        try store.deleteProject(id: first.id)
        #expect(try areaChildren(store) == [second.id])
    }

    @Test func storesTheSwatchHexAndTrimsInput() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())

        let created = try store.createProject(
            title: "  Thesis  ", color: .coral, description: "  ")

        #expect(created.payload == .project(ProjectContent(title: "Thesis", color: "#ff7480", description: nil)))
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

    @Test func hidesArchivedAndNonProjectRows() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()

        try store.createProject(title: "Visible", color: .mint, description: "")

        try database.dbQueue.write { db in
            var archived = Block(ownerID: ownerID,
                                 payload: .project(ProjectContent(title: "Archived")),
                                 updatedAt: Date())
            archived.archivedAt = Date()
            try BlockRecord(archived).insert(db)

            try BlockRecord(Block(ownerID: ownerID,
                                  payload: .note(NoteContent(title: "Not a project")),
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

        #expect(updated.payload == .project(ProjectContent(title: "Thesis v2", color: "#ff7480", description: nil)))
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

    @Test func deleteRemovesTheWholeSubtree() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let ownerID = try database.ownerID()

        let doomed = try store.createProject(title: "Doomed", color: .mint, description: "")
        let kept = try store.createProject(title: "Kept", color: .mint, description: "")

        let note = Block(ownerID: ownerID, parentID: doomed.id,
                         payload: .note(NoteContent(title: "Child")), updatedAt: Date())
        let text = Block(ownerID: ownerID, parentID: note.id,
                         payload: .text(TextContent(text: "Grandchild")), updatedAt: Date())
        let keptNote = Block(ownerID: ownerID, parentID: kept.id,
                             payload: .note(NoteContent(title: "Other child")), updatedAt: Date())
        try database.dbQueue.write { db in
            for block in [note, text, keptNote] { try BlockRecord(block).insert(db) }
        }

        try store.deleteProject(id: doomed.id)

        #expect(store.projects == [kept])

        let remainingIDs = try database.dbQueue.read { db in
            try String.fetchAll(db, sql: "SELECT id FROM blocks")
        }
        #expect(Set(remainingIDs) == Set([store.defaultAreaID, kept.id, keptNote.id].map(\.uuidString)))

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.projects == [kept])
    }

    private func areaChildren(_ store: ProjectStore) throws -> [UUID] {
        try store.database.dbQueue.read { db in
            try #require(try BlockRecord.fetchOne(db, key: store.defaultAreaID.uuidString)).block().children
        }
    }

    private func titles(_ store: ProjectStore) -> [String] {
        store.projects.compactMap {
            if case let .project(content) = $0.payload { content.title } else { nil }
        }
    }

    @Test func gathersCalendarBlocksFromEveryProjectAndSkipsContent() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let first = try store.createProject(title: "First", color: .mint, description: "")
        let second = try store.createProject(title: "Second", color: .coral, description: "")
        let day = CalendarDate("2026-11-11")!

        let (task, _) = try store.blocks.insertChild(
            .task(.unplaced(date: day), TaskContent(title: "Task")), inParent: first.id, after: nil)
        let (event, _) = try store.blocks.insertChild(
            .event(.unplaced(startDate: day, durationMinutes: 30), EventContent(title: "Event")),
            inParent: second.id, after: nil)
        try store.blocks.insertChild(.text(TextContent(text: "Note")), inParent: first.id, after: nil)

        let gathered = try store.calendarBlocksAcrossProjects()

        #expect(gathered.map(\.id) == [task.id, event.id])
    }

    @Test func projectsAreShownOnTheCalendarByDefault() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.createProject(title: "New", color: .mint, description: "")
        try store.load()

        #expect(store.hiddenCalendarProjectIDs.isEmpty)
    }

    @Test func calendarVisibilityPersistsAcrossLoads() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        let hidden = try store.createProject(title: "Hidden", color: .mint, description: "")
        let shown = try store.createProject(title: "Shown", color: .coral, description: "")

        try store.setShownOnCalendar(false, projectIDs: [hidden.id])
        try store.setShownOnCalendar(false, projectIDs: [shown.id])
        try store.setShownOnCalendar(true, projectIDs: [shown.id])

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.hiddenCalendarProjectIDs == [hidden.id])
    }

    @Test func deletedProjectsDropOutOfTheHiddenSet() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let deleted = try store.createProject(title: "Deleted", color: .mint, description: "")
        let other = try store.createProject(title: "Other", color: .coral, description: "")
        try store.setShownOnCalendar(false, projectIDs: [deleted.id])

        try store.deleteProject(id: deleted.id)
        try store.setShownOnCalendar(false, projectIDs: [other.id])

        #expect(store.hiddenCalendarProjectIDs == [other.id])
    }

    // MARK: - Last-used project

    @Test func newItemsStartInTheFirstTickedProjectWhenNoneWasUsed() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let unticked = try store.createProject(title: "Unticked", color: .mint, description: "")
        let ticked = try store.createProject(title: "Ticked", color: .coral, description: "")
        try store.setShownOnCalendar(false, projectIDs: [unticked.id])

        #expect(store.newItemProject?.id == ticked.id)
    }

    @Test func theLastUsedProjectPersistsAcrossLoads() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.createProject(title: "First", color: .mint, description: "")
        let used = try store.createProject(title: "Used", color: .coral, description: "")
        try store.setLastUsedProject(used.id)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.newItemProject?.id == used.id)
    }

    @Test func anUntickedLastUsedProjectIsStillUsed() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.createProject(title: "First", color: .mint, description: "")
        let used = try store.createProject(title: "Used", color: .coral, description: "")
        try store.setLastUsedProject(used.id)
        try store.setShownOnCalendar(false, projectIDs: [used.id])

        #expect(store.newItemProject?.id == used.id)
    }

    @Test func aDeletedLastUsedProjectFallsBackToTheFirstTicked() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        let first = try store.createProject(title: "First", color: .mint, description: "")
        let used = try store.createProject(title: "Used", color: .coral, description: "")
        try store.setLastUsedProject(used.id)
        try store.deleteProject(id: used.id)

        #expect(store.newItemProject?.id == first.id)
    }
}
