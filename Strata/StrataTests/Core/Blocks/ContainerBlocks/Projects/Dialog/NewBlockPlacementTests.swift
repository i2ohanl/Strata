//
//  NewBlockPlacementTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct NewBlockPlacementTests {
    let uni = UUID(), courses = UUID(), home = UUID(), other = UUID()
    let thesis = UUID(), statistics = UUID(), kitchen = UUID(), taxes = UUID()

    private func placement(_ destination: NewBlockPlacement.Destination, otherProjects: [UUID]? = nil,
                           collapsed: Bool = false) -> NewBlockPlacement {
        NewBlockPlacement(areas: [
            .init(id: uni, projectIDs: [thesis], isCollapsed: collapsed),
            .init(id: courses, parentID: uni, projectIDs: [statistics], isCollapsed: collapsed),
            .init(id: home, projectIDs: [kitchen], isCollapsed: collapsed),
            .init(id: other, projectIDs: otherProjects ?? [taxes], isCollapsed: collapsed),
        ], defaultAreaID: other, destination: destination)
    }

    @Test func aProjectGoesLastInItsArea() {
        let place = placement(.project(inArea: uni))
        #expect(place.above.map(\.id) == [uni, courses, statistics, thesis])
        #expect(place.below.map(\.id) == [home, kitchen, other, taxes])
        #expect(place.depth == 1)
    }

    @Test func aProjectInASubAreaIsIndentedUnderIt() {
        let place = placement(.project(inArea: courses))
        #expect(place.above.map(\.id) == [uni, courses, statistics])
        #expect(place.below.first?.id == thesis)
        #expect(place.depth == 2)
    }

    @Test func otherProjectsShowsWhileEmptyOnlyWhenTheProjectGoesThere() {
        let inOther = placement(.project(inArea: other), otherProjects: [])
        #expect(inOther.above.last?.id == other)
        #expect(inOther.below.isEmpty)
        #expect(!placement(.project(inArea: home), otherProjects: []).below.contains { $0.id == other })
    }

    @Test func aProjectInANewAreaSitsUnderItJustAboveOtherProjects() {
        let place = placement(.projectInNewArea)
        #expect(place.above.map(\.id) == [uni, courses, statistics, thesis, home, kitchen, NewBlockPlacement.newAreaID])
        #expect(place.below.map(\.id) == [other, taxes])
        #expect(place.depth == 1)
    }

    @Test func anAreaGoesAfterItsParentsSubAreasAndBeforeItsProjects() {
        let place = placement(.area(inside: uni))
        #expect(place.above.map(\.id) == [uni, courses, statistics])
        #expect(place.below.map(\.id) == [thesis, home, kitchen, other, taxes])
        #expect(place.depth == 1)
    }

    @Test func aTopLevelAreaGoesJustAboveOtherProjects() {
        let place = placement(.area(inside: nil))
        #expect(place.above.last?.id == kitchen)
        #expect(place.below.map(\.id) == [other, taxes])
        #expect(place.depth == 0)
    }

    @Test func collapsedAreasAreShownOpen() {
        #expect(placement(.project(inArea: uni), collapsed: true) == placement(.project(inArea: uni)))
    }
}
