//
//  DayPeekTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct DayPeekTests {
    private let monday = CalendarDate("2026-12-28")!
    private let tuesday = CalendarDate("2026-12-29")!

    private func open(on day: CalendarDate) -> DayPeek {
        var peek = DayPeek()
        peek.hover(day)
        peek.setCommandHeld(true)
        peek.openPendingDay()
        return peek
    }

    @Test func hoveringWithoutCommandOpensNothing() {
        var peek = DayPeek()
        peek.hover(monday)
        peek.openPendingDay()
        #expect(peek.pendingDay == nil)
        #expect(peek.shownDay == nil)
    }

    @Test func theFirstDayWaitsForTheDelay() {
        var peek = DayPeek()
        peek.setCommandHeld(true)
        peek.hover(monday)
        #expect(peek.pendingDay == monday)
        #expect(peek.shownDay == nil)
        peek.openPendingDay()
        #expect(peek.shownDay == monday)
        #expect(peek.pendingDay == nil)
    }

    @Test func movingOnBeforeTheDelayWaitsOnTheNewDay() {
        var peek = DayPeek()
        peek.setCommandHeld(true)
        peek.hover(monday)
        peek.hover(tuesday)
        #expect(peek.pendingDay == tuesday)
        #expect(peek.shownDay == nil)
    }

    @Test func onceOpenItFollowsThePointerAtOnce() {
        var peek = open(on: monday)
        peek.hover(tuesday)
        #expect(peek.shownDay == tuesday)
    }

    @Test func leavingTheMonthKeepsTheDay() {
        var peek = open(on: monday)
        peek.hover(nil)
        #expect(peek.shownDay == monday)
    }

    @Test func lettingGoOfCommandCloses() {
        var peek = open(on: monday)
        peek.setCommandHeld(false)
        #expect(peek.shownDay == nil)
        #expect(peek.pendingDay == nil)
    }

    @Test func holdingCommandAgainWaitsAgain() {
        var peek = open(on: monday)
        peek.setCommandHeld(false)
        peek.setCommandHeld(true)
        #expect(peek.shownDay == nil)
        #expect(peek.pendingDay == monday)
    }
}
