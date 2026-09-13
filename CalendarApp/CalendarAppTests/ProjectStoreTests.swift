//
//  ProjectStoreTests.swift
//  CalendarAppTests
//

import Foundation
import GRDB
import Testing
@testable import CalendarApp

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
