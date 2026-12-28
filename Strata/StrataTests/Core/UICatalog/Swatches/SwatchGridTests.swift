//
//  SwatchGridTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct SwatchGridTests {
    private let grid = SwatchGrid(count: 14, columns: 7)

    @Test func movesAlongAndBetweenRows() {
        #expect(grid.index(from: 2, moving: .right) == 3)
        #expect(grid.index(from: 2, moving: .left) == 1)
        #expect(grid.index(from: 2, moving: .down) == 9)
        #expect(grid.index(from: 9, moving: .up) == 2)
    }

    @Test func runsOnFromOneRowToTheNext() {
        #expect(grid.index(from: 6, moving: .right) == 7)
        #expect(grid.index(from: 7, moving: .left) == 6)
    }

    @Test func staysPutAtTheEdges() {
        #expect(grid.index(from: 0, moving: .left) == 0)
        #expect(grid.index(from: 3, moving: .up) == 3)
        #expect(grid.index(from: 13, moving: .right) == 13)
        #expect(grid.index(from: 10, moving: .down) == 10)
    }

    @Test func staysPutWhereAShortLastRowHasNoSwatch() {
        #expect(SwatchGrid(count: 10, columns: 7).index(from: 5, moving: .down) == 5)
    }
}
