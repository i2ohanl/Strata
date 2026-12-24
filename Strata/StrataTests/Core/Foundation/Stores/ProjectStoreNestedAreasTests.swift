//
//  ProjectStoreNestedAreasTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

@MainActor
struct ProjectStoreNestedAreasTests {
    private let database: AppDatabase
    private let store: ProjectStore

    init() throws {
        database = try AppDatabase.inMemory()
        store = try ProjectStore(database: database)
        try store.load()
    }

    @Test func subAreasFollowTheirAreaToAnyDepth() throws {
        let uni = try area("Uni")
        let health = try area("Health")
        let first = try area("Semester 1", in: uni)
        let second = try area("Semester 2", in: uni)
        let math = try area("Math", in: first)

        #expect(math.parentID == first.id)
        #expect(store.areas.map(\.areaTitle) == ["Uni", "Semester 1", "Math", "Semester 2", "Health", "Other projects"])
        #expect(current(uni).children == [first.id, second.id])
        #expect(try storedOrder() == [uni.id, health.id])
        try expectReloadMatches()
    }

    @Test func subAreasComeBeforeAnAreasOwnProjects() throws {
        let uni = try area("Uni")
        let thesis = try project("Thesis", in: uni)
        let semester = try area("Semester 1", in: uni)
        let algorithms = try project("Algorithms", in: semester)
        let admin = try project("Admin", in: uni)

        #expect(current(uni).children == [semester.id, thesis.id, admin.id])
        #expect(store.projects.map(\.id) == [algorithms.id, thesis.id, admin.id])
        #expect(store.projects(in: current(uni)).map(\.id) == [thesis.id, admin.id])
        try expectReloadMatches()
    }

    @Test func aProjectsIndexSkipsTheSubAreas() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1", in: uni)
        let thesis = try project("Thesis", in: uni)
        let loose = try store.createProject(title: "Loose", color: .mint, description: "")

        try store.moveProject(id: loose.id, toArea: uni.id, at: 0)

        #expect(current(uni).children == [semester.id, loose.id, thesis.id])
        try expectReloadMatches()
    }

    @Test func anAreaMovesInAndBackOutWithEverythingInIt() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1")
        let math = try area("Math", in: semester)
        let algebra = try project("Algebra", in: math)
        let thesis = try project("Thesis", in: uni)

        try store.moveArea(id: semester.id, into: uni.id, at: 0)
        #expect(store.areas.map(\.id) == [uni.id, semester.id, math.id, store.defaultAreaID])
        #expect(current(uni).children == [semester.id, thesis.id])
        #expect(store.projects.map(\.id) == [algebra.id, thesis.id])
        #expect(try storedOrder() == [uni.id])
        try expectReloadMatches()

        try store.moveArea(id: semester.id, into: nil, at: 0)
        #expect(store.areas.map(\.id) == [semester.id, math.id, uni.id, store.defaultAreaID])
        #expect(current(semester).parentID == nil)
        #expect(current(uni).children == [thesis.id])
        #expect(try storedOrder() == [semester.id, uni.id])
        try expectReloadMatches()
    }

    @Test func subAreasReorderInsideTheirArea() throws {
        let uni = try area("Uni")
        let first = try area("Semester 1", in: uni)
        let second = try area("Semester 2", in: uni)
        let thesis = try project("Thesis", in: uni)

        try store.moveArea(id: first.id, into: uni.id, at: 9)

        #expect(current(uni).children == [second.id, first.id, thesis.id])
        try expectReloadMatches()
    }

    @Test func anAreaCantGoInsideItselfOrOtherProjects() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1", in: uni)
        let before = store.areas

        #expect(throws: ProjectStoreError.areaInsideItself) { try store.moveArea(id: uni.id, into: uni.id, at: 0) }
        #expect(throws: ProjectStoreError.areaInsideItself) { try store.moveArea(id: uni.id, into: semester.id, at: 0) }
        #expect(throws: ProjectStoreError.defaultAreaHoldsOnlyProjects) {
            try store.moveArea(id: uni.id, into: store.defaultAreaID, at: 0)
        }
        #expect(throws: ProjectStoreError.defaultAreaHoldsOnlyProjects) {
            try store.createArea(title: "Misc", in: store.defaultAreaID)
        }

        #expect(store.areas == before)
        try expectReloadMatches()
    }

    @Test func anAreaHoldingOnlySubAreasCantBeDeleted() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1", in: uni)

        #expect(throws: ProjectStoreError.areaNotEmpty(uni.id)) { try store.deleteArea(id: uni.id) }

        try store.deleteArea(id: semester.id)
        #expect(current(uni).children.isEmpty)
        try expectReloadMatches()

        try store.deleteArea(id: uni.id)
        #expect(store.areas.map(\.id) == [store.defaultAreaID])
        try expectReloadMatches()
    }

    @Test func severalAreasCollapseAndOpenTogether() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1", in: uni)
        let health = try area("Health")

        try store.setCollapsed(true, areaIDs: [uni.id, semester.id, store.defaultAreaID])
        #expect(store.collapsedAreaIDs == [uni.id, semester.id, store.defaultAreaID])
        try expectReloadMatches()

        try store.setCollapsed(false, areaIDs: [semester.id, health.id, store.defaultAreaID])
        #expect(store.collapsedAreaIDs == [uni.id])
        try expectReloadMatches()
    }

    @Test func puttingSomethingInANestedAreaOpensTheWholeBranch() throws {
        let uni = try area("Uni")
        let semester = try area("Semester 1", in: uni)
        let health = try area("Health")
        func collapseAll() throws {
            for area in [uni, semester, health] { try store.setCollapsed(true, areaID: area.id) }
        }

        try collapseAll()
        try project("Algorithms", in: semester)
        #expect(store.collapsedAreaIDs == [health.id])
        try expectReloadMatches()

        try collapseAll()
        let math = try area("Math", in: semester)
        #expect(store.collapsedAreaIDs == [health.id])
        try expectReloadMatches()

        try store.moveArea(id: math.id, into: nil, at: 0)
        try collapseAll()
        try store.moveArea(id: math.id, into: semester.id, at: 0)
        #expect(store.collapsedAreaIDs == [health.id])
        try expectReloadMatches()
    }

    @Test func anAreasBranchCoversProjectsAtEveryDepth() throws {
        let uni = try area("Uni")
        let math = try area("Math", in: try area("Semester 1", in: uni))
        let health = try area("Health")
        let algebra = try project("Algebra", in: math)
        let thesis = try project("Thesis", in: uni)
        try project("Run", in: health)

        #expect(store.projectsInBranch(of: uni).map(\.id) == [algebra.id, thesis.id])
        #expect(store.projectsInBranch(of: math).map(\.id) == [algebra.id])
    }

    @Test func aFailedMoveChangesNothing() throws {
        let uni = try area("Uni")
        let health = try area("Health")
        let before = store.areas
        try database.dbQueue.write { db in
            try db.execute(sql: """
                CREATE TRIGGER refuse BEFORE UPDATE OF parent_id ON blocks WHEN NEW.parent_id IS NOT OLD.parent_id
                BEGIN SELECT RAISE(ABORT, 'refused'); END
                """)
        }

        #expect(throws: DatabaseError.self) { try store.moveArea(id: health.id, into: uni.id, at: 0) }

        #expect(store.areas == before)
        #expect(try storedOrder() == [uni.id, health.id])
        try expectReloadMatches()
    }

    // MARK: - Helpers

    private func area(_ title: String, in parent: Block? = nil) throws -> Block {
        try #require(try store.createArea(title: title, in: parent?.id))
    }

    @discardableResult
    private func project(_ title: String, in area: Block) throws -> Block {
        try store.createProject(title: title, color: .mint, description: "", in: .existing(area.id))
    }

    private func current(_ area: Block) -> Block {
        store.areas.first { $0.id == area.id } ?? area
    }

    private func storedOrder() throws -> [UUID] {
        try database.dbQueue.read { try $0.settingIDs(ProjectStore.areaOrderKey) }
    }

    private func expectReloadMatches(sourceLocation: SourceLocation = #_sourceLocation) throws {
        let reloaded = try ProjectStore(database: database)
        try reloaded.load()
        #expect(reloaded.areas == store.areas, sourceLocation: sourceLocation)
        #expect(reloaded.projects == store.projects, sourceLocation: sourceLocation)
        #expect(reloaded.collapsedAreaIDs == store.collapsedAreaIDs, sourceLocation: sourceLocation)
    }
}
