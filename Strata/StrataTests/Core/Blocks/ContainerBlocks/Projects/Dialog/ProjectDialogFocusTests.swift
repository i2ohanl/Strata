//
//  ProjectDialogFocusTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct ProjectDialogFocusTests {
    @Test func tabGoesRoundTheProjectFieldsAndBackToTheName() {
        let stops = ProjectDialogFocus.projectStops(isNamingArea: false)
        #expect(stops == [.title, .area, .color, .description, .cancel, .create, .tabs])
        #expect(ProjectDialogFocus.title.next(in: stops) == .area)
        #expect(ProjectDialogFocus.tabs.next(in: stops) == .title)
        #expect(ProjectDialogFocus.title.next(in: stops, backwards: true) == .tabs)
        #expect(ProjectDialogFocus.color.next(in: stops, backwards: true) == .area)
    }

    @Test func namingAnAreaTakesTheAreaMenusPlace() {
        let stops = ProjectDialogFocus.projectStops(isNamingArea: true)
        #expect(ProjectDialogFocus.title.next(in: stops) == .newAreaName)
        #expect(ProjectDialogFocus.newAreaName.next(in: stops) == .color)
    }

    @Test func aStopThatIsGoneStartsAgainFromTheName() {
        #expect(ProjectDialogFocus.color.next(in: ProjectDialogFocus.areaStops) == .title)
    }
}
