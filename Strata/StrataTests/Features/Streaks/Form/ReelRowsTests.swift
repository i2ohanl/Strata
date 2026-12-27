//
//  ReelRowsTests.swift
//  StrataTests
//

import CoreGraphics
import Testing
@testable import Strata

struct ReelRowsTests {
    private let rows = ReelRows(itemCount: 8, rowHeight: 58, visibleHeight: 140)

    @Test(arguments: 0..<8)
    func startsOnTheItemWithRoomToSpinBothWays(item: Int) {
        let row = rows.startRow(for: item)
        #expect(rows.item(at: row) == item)
        #expect(row > rows.count / 3 && row < rows.count * 2 / 3)
    }

    @Test func offsetAndCenteredRowAgree() {
        #expect(rows.centeredRow(at: rows.offset(centering: 403)) == 403)
        #expect(rows.centeredRow(at: rows.offset(centering: 403) + 28) == 403)
        #expect(rows.centeredRow(at: rows.offset(centering: 403) + 30) == 404)
    }

    @Test func goesRoundFromTheLastItemToTheFirst() {
        #expect(rows.item(at: rows.startRow(for: 7) + 1) == 0)
    }

    @Test func neverLeavesTheReel() {
        #expect(rows.centeredRow(at: -5_000) == 0)
        #expect(rows.centeredRow(at: 1_000_000) == rows.count - 1)
    }

    @Test func steppingPastEitherEndStaysOnTheReel() {
        #expect(rows.clamped(-1) == 0)
        #expect(rows.clamped(rows.count) == rows.count - 1)
        #expect(rows.clamped(403) == 403)
    }

    @Test(arguments: [(-1, 7), (-8, 0), (-9, 7)])
    func aRowAboveTheFirstStillHasAnItem(row: Int, item: Int) {
        #expect(rows.item(at: row) == item)
    }
}
