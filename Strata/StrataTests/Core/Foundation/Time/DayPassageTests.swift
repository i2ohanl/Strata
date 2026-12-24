//
//  DayPassageTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct DayPassageTests {
    private let today = CalendarDate(year: 2026, month: 12, day: 4)!
    private let window = 8 * 60..<22 * 60

    private func passage(at time: String) -> DayPassage {
        DayPassage(today: today, now: ClockTime(time)!)
    }

    @Test func anEarlierDayHasFullyPassed() {
        let yesterday = CalendarDate(year: 2026, month: 12, day: 3)!

        #expect(passage(at: "00:00").passedMinutes(of: window, on: yesterday) == window.count)
        #expect(passage(at: "00:00").passedFraction(of: window, on: yesterday) == 1)
    }

    @Test func aLaterDayHasNotStarted() {
        let tomorrow = CalendarDate(year: 2026, month: 12, day: 5)!

        #expect(passage(at: "23:59").passedFraction(of: window, on: tomorrow) == 0)
    }

    @Test func todayIsPartlyPassedInsideTheStretch() {
        #expect(passage(at: "15:00").passedMinutes(of: window, on: today) == 7 * 60)
        #expect(passage(at: "15:00").passedFraction(of: window, on: today) == 0.5)
    }

    @Test func todayIsClampedToTheStretch() {
        #expect(passage(at: "07:30").passedFraction(of: window, on: today) == 0)
        #expect(passage(at: "22:00").passedFraction(of: window, on: today) == 1)
        #expect(passage(at: "23:15").passedMinutes(of: window, on: today) == window.count)
    }

    @Test func anEmptyStretchHasNothingToPass() {
        #expect(passage(at: "12:00").passedFraction(of: 600..<600, on: today) == 0)
    }
}
