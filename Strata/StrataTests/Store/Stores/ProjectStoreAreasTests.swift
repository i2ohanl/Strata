//
//  ProjectStoreAreasTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

@MainActor
struct ProjectStoreAreasTests {
    @Test func startsWithOnlyOtherProjects() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.load()

        #expect(store.areas.map(\.id) == [store.defaultAreaID])
        #expect(store.defaultArea?.payload == .area(AreaContent(title: "Other projects")))
    }

    @Test func newAreasGoBeforeOtherProjectsAndKeepTheirOrder() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()

        let health = try #require(try store.createArea(title: "  Health  "))
        let uni = try #require(try store.createArea(title: "Uni"))

        #expect(health.payload == .area(AreaContent(title: "Health")))
        #expect(store.areas.map(\.id) == [health.id, uni.id, store.defaultAreaID])

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas.map(\.id) == [health.id, uni.id, store.defaultAreaID])
    }

    @Test func aBlankNameCreatesNothing() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.load()

        #expect(try store.createArea(title: "   ") == nil)
        #expect(store.areas.count == 1)
    }

    @Test func renamePersistsAndOtherProjectsIsFixed() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let area = try #require(try store.createArea(title: "Helth"))

        try store.renameArea(id: area.id, title: "Health")

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas.first?.payload == .area(AreaContent(title: "Health")))
        #expect(throws: ProjectStoreError.defaultAreaIsFixed) {
            try store.renameArea(id: store.defaultAreaID, title: "Misc")
        }
    }

    @Test func onlyAnEmptyUserAreaCanBeDeleted() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let empty = try #require(try store.createArea(title: "Empty"))
        let full = try #require(try store.createArea(title: "Full"))
        let project = try store.createProject(title: "Thesis", color: .mint, description: "")
        try moveProject(project.id, into: full.id, database)
        try store.load()

        #expect(throws: ProjectStoreError.areaNotEmpty(full.id)) { try store.deleteArea(id: full.id) }
        #expect(throws: ProjectStoreError.defaultAreaIsFixed) { try store.deleteArea(id: store.defaultAreaID) }

        try store.deleteArea(id: empty.id)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas.map(\.id) == [full.id, store.defaultAreaID])
        #expect(try database.dbQueue.read { try $0.settingIDs(ProjectStore.areaOrderKey) } == [full.id])
    }

    @Test func collapsedAreasAreRemembered() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let area = try #require(try store.createArea(title: "Health"))

        try store.setCollapsed(true, areaID: area.id)
        try store.setCollapsed(true, areaID: store.defaultAreaID)
        try store.setCollapsed(false, areaID: area.id)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.collapsedAreaIDs == [store.defaultAreaID])
    }

    @Test func projectsFollowTheirAreasAndEachAreasChildren() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let area = try #require(try store.createArea(title: "Health"))
        let loose = try store.createProject(title: "Loose", color: .mint, description: "")
        let first = try store.createProject(title: "First", color: .mint, description: "")
        let second = try store.createProject(title: "Second", color: .mint, description: "")
        try moveProject(second.id, into: area.id, database)
        try moveProject(first.id, into: area.id, database)

        try store.load()

        #expect(store.projects.map(\.id) == [second.id, first.id, loose.id])
        #expect(store.projects(in: try #require(store.areas.first)).map(\.id) == [second.id, first.id])
    }

    @Test func movingAProjectRewritesBothAreasAndOpensTheTarget() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let area = try #require(try store.createArea(title: "Health"))
        let first = try store.createProject(title: "First", color: .mint, description: "")
        let second = try store.createProject(title: "Second", color: .mint, description: "")
        try store.setCollapsed(true, areaID: area.id)

        try store.moveProject(id: second.id, toArea: area.id, at: 0)
        try store.moveProject(id: first.id, toArea: area.id, at: 0)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas.map(\.children) == [[first.id, second.id], []])
        #expect(reloaded.projects.map(\.parentID) == [area.id, area.id])
        #expect(reloaded.collapsedAreaIDs.isEmpty)
        #expect(store.projects.map(\.id) == [first.id, second.id])
    }

    @Test func reorderingInsideAnAreaKeepsEveryProjectOnce() throws {
        let store = try ProjectStore(database: try AppDatabase.inMemory())
        try store.load()
        let a = try store.createProject(title: "A", color: .mint, description: "")
        let b = try store.createProject(title: "B", color: .mint, description: "")
        let c = try store.createProject(title: "C", color: .mint, description: "")

        try store.moveProject(id: a.id, toArea: store.defaultAreaID, at: 2)

        #expect(store.defaultArea?.children == [b.id, c.id, a.id])
        #expect(store.projects.map(\.id) == [b.id, c.id, a.id])
    }

    @Test func movingAnAreaKeepsOtherProjectsLast() throws {
        let database = try AppDatabase.inMemory()
        let store = try ProjectStore(database: database)
        try store.load()
        let health = try #require(try store.createArea(title: "Health"))
        let uni = try #require(try store.createArea(title: "Uni"))

        try store.moveArea(id: health.id, to: 5)

        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas.map(\.id) == [uni.id, health.id, store.defaultAreaID])
        #expect(throws: ProjectStoreError.defaultAreaIsFixed) { try store.moveArea(id: store.defaultAreaID, to: 0) }
    }

    @Test func anAreaMissingFromTheStoredOrderFollowsInRowidOrder() {
        let owner = UUID()
        let defaultArea = Block(ownerID: owner, payload: .area(AreaContent(title: "Other projects")), updatedAt: Date())
        let a = Block(ownerID: owner, payload: .area(AreaContent(title: "A")), updatedAt: Date())
        let b = Block(ownerID: owner, payload: .area(AreaContent(title: "B")), updatedAt: Date())

        let ordered = ProjectStore.sidebarOrder([defaultArea, a, b], stored: [b.id], defaultAreaID: defaultArea.id)

        #expect(ordered.map(\.id) == [b.id, a.id, defaultArea.id])
    }

    /// Stands in for moving a project until the store can: appends it to the area and drops it from the old one.
    private func moveProject(_ projectID: UUID, into areaID: UUID, _ database: AppDatabase) throws {
        try database.dbQueue.write { db in
            var project = try #require(try BlockRecord.fetchOne(db, key: projectID.uuidString)).block()
            if let oldID = project.parentID {
                var old = try #require(try BlockRecord.fetchOne(db, key: oldID.uuidString)).block()
                old.children.removeAll { $0 == projectID }
                try BlockRecord(old).update(db)
            }
            var area = try #require(try BlockRecord.fetchOne(db, key: areaID.uuidString)).block()
            area.children.append(projectID)
            try BlockRecord(area).update(db)
            project.parentID = areaID
            try BlockRecord(project).update(db)
        }
    }
}
