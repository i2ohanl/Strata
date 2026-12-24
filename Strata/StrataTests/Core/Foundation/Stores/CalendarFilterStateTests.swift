//
//  CalendarFilterStateTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct CalendarFilterStateTests {
    @Test func comesFromHowManyAreShown() {
        #expect(CalendarFilterState(shown: 0, of: 2) == .none)
        #expect(CalendarFilterState(shown: 1, of: 2) == .some)
        #expect(CalendarFilterState(shown: 2, of: 2) == .all)
    }

    @Test func onlyAFullyShownRowIsHiddenByAClick() {
        #expect(CalendarFilterState.none.showsAfterClick)
        #expect(CalendarFilterState.some.showsAfterClick)
        #expect(!CalendarFilterState.all.showsAfterClick)
    }
}
