//
//  StreakCardFocusOrderTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct StreakCardFocusOrderTests {
    private let first = UUID()
    private let second = UUID()

    private func order(_ size: StreakCardSize) -> StreakCardFocusOrder {
        StreakCardFocusOrder(streakIDs: [first, second], size: size)
    }

    @Test func goesFromTheHeaderThroughTheStreaks() {
        #expect(order(.grid).stops == [.header, .streak(first), .streak(second)])
        #expect(order(.grid).stop(.next, from: .header) == .streak(first))
        #expect(order(.list).stop(.previous, from: .streak(second)) == .streak(first))
    }

    @Test func endsHaveNothingBeyondThem() {
        #expect(order(.grid).stop(.next, from: .streak(second)) == nil)
        #expect(order(.grid).stop(.previous, from: .header) == nil)
    }

    @Test func aCollapsedCardStopsOnlyAtItsHeader() {
        #expect(order(.collapsed).stops == [.header])
    }

    @Test func anEmptyCardIsSkipped() {
        #expect(StreakCardFocusOrder(streakIDs: [], size: .grid).stops.isEmpty)
    }
}
