//
//  NewItemDaysTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct NewItemDaysTests {
    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }

    @Test func aDoubleClickIsOneSettledDay() {
        let days = NewItemDays(on: date("2026-12-08"))
        #expect(days.first == date("2026-12-08"))
        #expect(days.last == date("2026-12-08"))
        #expect(days.anchor == date("2026-12-08"))
        #expect(days.isSettled)
        #expect(days.isSingleDay)
    }

    @Test func aDragForwardsRunsFromWhereItStartedToWhereItWasLetGo() {
        let days = NewItemDays(dragFrom: date("2026-12-08"), to: date("2026-12-10"), isSettled: true)
        #expect(days.first == date("2026-12-08"))
        #expect(days.last == date("2026-12-10"))
        #expect(days.anchor == date("2026-12-10"))
        #expect(!days.isSingleDay)
    }

    @Test func aDragBackwardsIsPutInOrderAndAnchorsWhereItWasLetGo() {
        let days = NewItemDays(dragFrom: date("2026-12-10"), to: date("2026-12-08"), isSettled: false)
        #expect(days.first == date("2026-12-08"))
        #expect(days.last == date("2026-12-10"))
        #expect(days.anchor == date("2026-12-08"))
        #expect(!days.isSettled)
    }
}
