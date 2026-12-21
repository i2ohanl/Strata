//
//  StreakProgressDueTextTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct StreakProgressDueTextTests {
    /// A Sunday.
    private let today = CalendarDate("2027-01-10")!

    private func progress(markedDaysAgo: [Int]) -> StreakProgress {
        StreakProgress(
            markedDays: Set(markedDaysAgo.map { today.adding(days: -$0) }),
            target: StreakTarget(daysPerWeek: 3, from: today), today: today)
    }

    @Test func withNothingToLoseItInvitesAStart() {
        #expect(progress(markedDaysAgo: []).dueText(today: today) == "Start today")
    }

    @Test func aLaterDueDayIsNamed() {
        let progress = progress(markedDaysAgo: [0])

        #expect(progress.dueText(today: today) == "By \(today.adding(days: 5).formatted("EEE"))")
        #expect(!progress.isDue(on: today))
    }

    @Test func theLastDayToMarkIsDueToday() {
        let progress = progress(markedDaysAgo: [8, 7, 6, 5])

        #expect(progress.dueText(today: today) == "Due today")
        #expect(progress.isDue(on: today))
    }
}
