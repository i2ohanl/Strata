//
//  SidebarHighlightTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct SidebarHighlightTests {
    let uni = UUID(), thesis = UUID(), essay = UUID(), other = UUID()

    // Rows: uni, thesis, essay
    private func rows(uniCollapsed: Bool = false) -> SidebarRows {
        SidebarRows(areas: [
            .init(id: uni, projectIDs: [thesis, essay], isCollapsed: uniCollapsed),
        ], defaultAreaID: other)
    }

    private func move(
        _ highlight: inout SidebarHighlight, _ direction: SidebarHighlight.Direction, succeeds: Bool,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let moved = highlight.move(direction, in: rows(), startingAt: uni)
        #expect(moved == succeeds, sourceLocation: sourceLocation)
    }

    @Test func startsOnTheGivenRowThenMoves() {
        var highlight = SidebarHighlight()
        move(&highlight, .next, succeeds: true)
        #expect(highlight.shownRowID == uni)
        move(&highlight, .next, succeeds: true)
        #expect(highlight.shownRowID == thesis)
        move(&highlight, .previous, succeeds: true)
        #expect(highlight.shownRowID == uni)
    }

    @Test func staysPutAtTheEndsUntilWrappedRound() {
        var highlight = SidebarHighlight()
        highlight.enter(at: essay)
        move(&highlight, .next, succeeds: false)
        #expect(highlight.shownRowID == essay)
        highlight.wrapRound(.next, in: rows())
        #expect(highlight.shownRowID == uni)
        move(&highlight, .previous, succeeds: false)
        highlight.wrapRound(.previous, in: rows())
        #expect(highlight.shownRowID == essay)
    }

    @Test func aClickHidesItButTheNextKeyCarriesOnFromThere() {
        var highlight = SidebarHighlight()
        highlight.enter(at: uni)
        highlight.noteClick(on: thesis)
        #expect(highlight.shownRowID == nil)
        move(&highlight, .next, succeeds: true)
        #expect(highlight.shownRowID == essay)
    }

    @Test func comesBackToItsLastRowUnlessForgotten() {
        var highlight = SidebarHighlight()
        highlight.enter(at: thesis)
        highlight.enter(at: uni)
        #expect(highlight.shownRowID == thesis)
        highlight.forgetRow()
        highlight.enter(at: uni)
        #expect(highlight.shownRowID == uni)
    }

    @Test func fallsBackToTheAreaWhenItsRowIsHidden() {
        var highlight = SidebarHighlight()
        highlight.enter(at: thesis)
        highlight.follow(rows(uniCollapsed: true))
        #expect(highlight.shownRowID == uni)
    }
}
