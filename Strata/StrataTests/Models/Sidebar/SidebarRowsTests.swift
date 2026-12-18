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
        ], defaultAreaID: other, newArea: newArea)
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
        #expect(rows().move(from: 0, to: 5) == .area(health, toIndex: 1))
        #expect(rows().move(from: 3, to: 0) == .area(uni, toIndex: 0))
        #expect(rows().move(from: 3, to: 2) == .area(uni, toIndex: 1))
        #expect(rows().move(from: 0, to: 2) == nil)
        #expect(rows().move(from: 0, to: 3) == nil)
    }

    @Test func otherProjectsAndTheNewAreaRowDontMove() {
        let naming = UUID()
        #expect(rows().move(from: 5, to: 0) == nil)
        #expect(rows(newArea: naming).move(from: 5, to: 0) == nil)
    }
}
