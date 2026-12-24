//
//  SidebarRowsTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct SidebarRowsTests {
    let health = UUID(), uni = UUID(), other = UUID()
    let run = UUID(), physio = UUID(), thesis = UUID(), misc = UUID()

    private func rows(uniCollapsed: Bool = false, otherProjects: [UUID]? = nil, newArea: UUID? = nil) -> SidebarRows {
        SidebarRows(areas: [
            .init(id: health, projectIDs: [run, physio], isCollapsed: false),
            .init(id: uni, projectIDs: [thesis], isCollapsed: uniCollapsed),
            .init(id: other, projectIDs: otherProjects ?? [misc], isCollapsed: false),
        ], defaultAreaID: other, newArea: newArea.map { .init(id: $0) })
    }

    // Rows: 0 health, 1 run, 2 physio, 3 uni, 4 thesis, 5 other, 6 misc

    @Test func listsEachAreaThenItsOpenProjects() {
        #expect(rows().rows == [
            .area(health), .project(run, area: health), .project(physio, area: health),
            .area(uni), .project(thesis, area: uni),
            .area(other), .project(misc, area: other),
        ])
        #expect(rows(uniCollapsed: true).rows.contains(.project(thesis, area: uni)) == false)
    }

    @Test func otherProjectsIsLeftOutWhileEmptyAndNewAreaSitsBeforeIt() {
        let naming = UUID()
        #expect(rows(otherProjects: []).rows.last == .project(thesis, area: uni))
        #expect(rows(newArea: naming).rows[5] == .newArea(naming))
        #expect(rows(otherProjects: [], newArea: naming).rows.last == .newArea(naming))
    }

    @Test func stepsThroughShownRowsAndStopsAtTheEnds() {
        #expect(rows().rowID(after: health) == run)
        #expect(rows().rowID(after: physio) == uni)
        #expect(rows().rowID(before: uni) == physio)
        #expect(rows(uniCollapsed: true).rowID(after: uni) == other)
        #expect(rows().rowID(before: health) == nil)
        #expect(rows().rowID(after: misc) == nil)
        #expect(rows().firstRowID == health)
        #expect(rows().lastRowID == misc)
    }

    @Test func steppingSkipsTheRowBeingNamed() {
        let rows = rows(newArea: UUID())
        #expect(rows.rowID(after: thesis) == other)
        #expect(rows.rowID(before: other) == thesis)
    }

    @Test func aHiddenRowFallsBackToTheNearestShownArea() {
        let semester = UUID(), essay = UUID()
        func nested(uniCollapsed: Bool, semesterCollapsed: Bool) -> SidebarRows {
            SidebarRows(areas: [
                .init(id: uni, projectIDs: [thesis], isCollapsed: uniCollapsed),
                .init(id: semester, parentID: uni, projectIDs: [essay], isCollapsed: semesterCollapsed),
            ], defaultAreaID: other)
        }
        #expect(nested(uniCollapsed: false, semesterCollapsed: false).nearestShownRowID(to: essay) == essay)
        #expect(nested(uniCollapsed: false, semesterCollapsed: true).nearestShownRowID(to: essay) == semester)
        #expect(nested(uniCollapsed: true, semesterCollapsed: false).nearestShownRowID(to: essay) == uni)
        #expect(nested(uniCollapsed: false, semesterCollapsed: false).nearestShownRowID(to: UUID()) == nil)
    }

    @Test func reordersWithinAnArea() {
        #expect(rows().move(from: 1, to: 3) == .project(run, toArea: health, index: 1))
        #expect(rows().move(from: 2, to: 1) == .project(physio, toArea: health, index: 0))
    }

    @Test func joinsTheAreaAboveTheDrop() {
        #expect(rows().move(from: 1, to: 4) == .project(run, toArea: uni, index: 0))
        #expect(rows().move(from: 1, to: 5) == .project(run, toArea: uni, index: 1))
        #expect(rows().move(from: 6, to: 3) == .project(misc, toArea: health, index: 2))
        #expect(rows().move(from: 4, to: 7) == .project(thesis, toArea: other, index: 1))
    }

    @Test func droppedBelowACollapsedAreaGoesLast() {
        // Rows: 0 health, 1 run, 2 physio, 3 uni (collapsed), 4 other, 5 misc
        #expect(rows(uniCollapsed: true).move(from: 1, to: 4) == .project(run, toArea: uni, index: 1))
    }

    @Test func joinsAnEmptyAreaJustAboveOtherProjects() {
        let coding = UUID()
        let rows = SidebarRows(areas: [
            .init(id: coding, projectIDs: [], isCollapsed: false),
            .init(id: other, projectIDs: [misc, thesis], isCollapsed: false),
        ], defaultAreaID: other)

        #expect(rows.move(from: 3, to: 1) == .project(thesis, toArea: coding, index: 0))
    }

    @Test func aProjectCantGoAboveEveryArea() {
        #expect(rows().move(from: 1, to: 0) == nil)
    }

    @Test func anAreaMovesWithItsProjectsAndSnapsPastAnotherArea() {
        #expect(rows().move(from: 0, to: 5) == .area(health, into: nil, index: 1))
        #expect(rows().move(from: 3, to: 0) == .area(uni, into: nil, index: 0))
        #expect(rows().move(from: 3, to: 2) == nil)
        #expect(rows().move(from: 0, to: 6) == .area(health, into: nil, index: 1))
        #expect(rows().move(from: 0, to: 7) == .area(health, into: nil, index: 1))
        #expect(rows().move(from: 0, to: 2) == nil)
        #expect(rows().move(from: 0, to: 3) == nil)
    }

    @Test func otherProjectsAndTheNewAreaRowDontMove() {
        let naming = UUID()
        #expect(rows().move(from: 5, to: 0) == nil)
        #expect(rows(newArea: naming).move(from: 5, to: 0) == nil)
    }

    // MARK: - Nested areas

    let semester = UUID(), math = UUID(), algebra = UUID()

    // Rows: 0 uni, 1 semester, 2 math, 3 algebra, 4 thesis, 5 health, 6 run, 7 other, 8 misc
    private func nestedRows(collapsed: Set<UUID> = [], newArea: SidebarRows.NewArea? = nil) -> SidebarRows {
        SidebarRows(areas: [
            .init(id: uni, projectIDs: [thesis], isCollapsed: collapsed.contains(uni)),
            .init(id: semester, parentID: uni, projectIDs: [], isCollapsed: collapsed.contains(semester)),
            .init(id: math, parentID: semester, projectIDs: [algebra], isCollapsed: collapsed.contains(math)),
            .init(id: health, projectIDs: [run], isCollapsed: false),
            .init(id: other, projectIDs: [misc], isCollapsed: false),
        ], defaultAreaID: other, newArea: newArea)
    }

    @Test func subAreasAreIndentedAboveTheirAreasProjects() {
        let rows = nestedRows()
        #expect(rows.rows.map(\.id) == [uni, semester, math, algebra, thesis, health, run, other, misc])
        #expect(rows.rows.map { rows.depths[$0.id] } == [0, 1, 2, 3, 1, 0, 1, 0, 1])
    }

    @Test func collapsingAnAreaHidesItsWholeBranch() {
        #expect(nestedRows(collapsed: [uni]).rows.map(\.id) == [uni, health, run, other, misc])
        #expect(nestedRows(collapsed: [semester]).rows.map(\.id) == [uni, semester, thesis, health, run, other, misc])
    }

    @Test func anAreaNamedInsideAnotherFollowsItsSubAreas() {
        let naming = UUID()
        let rows = nestedRows(newArea: .init(id: naming, parentID: uni))
        #expect(rows.rows.map(\.id) == [uni, semester, math, algebra, naming, thesis, health, run, other, misc])
        #expect(rows.depths[naming] == 1)
    }

    @Test func aProjectJoinsTheNestedAreaAboveTheDrop() {
        #expect(nestedRows().move(from: 6, to: 4) == .project(run, toArea: math, index: 1))
        #expect(nestedRows().move(from: 6, to: 1) == .project(run, toArea: uni, index: 0))
        #expect(nestedRows(collapsed: [semester]).move(from: 4, to: 2) == .project(run, toArea: semester, index: 0))
    }

    @Test func aProjectJustBelowASubAreaJoinsItWhenDroppedInPlace() {
        #expect(nestedRows().move(from: 4, to: 4) == .project(thesis, toArea: math, index: 1))
        #expect(nestedRows().move(from: 4, to: 5) == .project(thesis, toArea: math, index: 1))
    }

    @Test func anAreaDroppedJustBelowAnOpenAreaGoesInsideItFirst() {
        #expect(nestedRows().move(from: 5, to: 1) == .area(health, into: uni, index: 0))
        #expect(nestedRows().move(from: 5, to: 3) == .area(health, into: math, index: 0))
        #expect(nestedRows().move(from: 0, to: 6) == .area(uni, into: health, index: 0))
    }

    @Test func anAreaDroppedBelowACollapsedAreaGoesAfterIt() {
        // Rows: 0 uni, 1 semester (collapsed), 2 thesis, 3 health, 4 run, 5 other, 6 misc
        #expect(nestedRows(collapsed: [semester]).move(from: 3, to: 2) == .area(health, into: uni, index: 1))
        // Rows: 0 uni (collapsed), 1 health, 2 run, 3 other, 4 misc
        #expect(nestedRows(collapsed: [uni]).move(from: 1, to: 1) == nil)
        #expect(nestedRows(collapsed: [uni]).move(from: 1, to: 0) == .area(health, into: nil, index: 0))
    }

    @Test func anAreaDroppedBelowAProjectGoesAfterThatProjectsArea() {
        #expect(nestedRows().move(from: 5, to: 4) == .area(health, into: semester, index: 1))
        #expect(nestedRows().move(from: 0, to: 7) == .area(uni, into: nil, index: 1))
    }

    @Test func aSubAreaComesBackOut() {
        #expect(nestedRows().move(from: 1, to: 0) == .area(semester, into: nil, index: 0))
        #expect(nestedRows().move(from: 1, to: 5) == .area(semester, into: nil, index: 1))
        #expect(nestedRows().move(from: 2, to: 5) == .area(math, into: nil, index: 1))
        #expect(nestedRows().move(from: 1, to: 9) == .area(semester, into: nil, index: 2))
    }

    @Test func anAreaCantBeDroppedInsideItsOwnBranchOrWhereItIs() {
        for destination in 1...5 { #expect(nestedRows().move(from: 0, to: destination) == nil) }
        for destination in 1...4 { #expect(nestedRows().move(from: 1, to: destination) == nil) }
        #expect(nestedRows().move(from: 5, to: 7) == nil)
    }

    @Test func anAreaJustBelowAnEmptyOneGoesInsideWhenDroppedInPlace() {
        let empty = UUID()
        let rows = SidebarRows(areas: [
            .init(id: empty, projectIDs: [], isCollapsed: false),
            .init(id: health, projectIDs: [run], isCollapsed: false),
        ], defaultAreaID: other)
        #expect(rows.move(from: 1, to: 1) == .area(health, into: empty, index: 0))
        #expect(rows.move(from: 1, to: 2) == .area(health, into: empty, index: 0))
        #expect(rows.move(from: 1, to: 3) == nil)
    }
}
