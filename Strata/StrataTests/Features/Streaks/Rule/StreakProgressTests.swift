//
//  StreakProgressTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

/// Days are numbered from a Monday, so day 1 is Monday and day 8 the Monday after.
struct StreakProgressTests {
    private func day(_ number: Int) -> CalendarDate {
        CalendarDate("2026-11-30")!.adding(days: number - 1)
    }

    private func progress(
        marked: [Int], target: Int, changes: [Int: Int] = [:], today: Int
    ) -> StreakProgress {
        var streakTarget = StreakTarget(daysPerWeek: target, from: day(1))
        for (number, daysPerWeek) in changes.sorted(by: { $0.key < $1.key }) {
            streakTarget.change(to: daysPerWeek, from: day(number))
        }
        return StreakProgress(markedDays: Set(marked.map(day)), target: streakTarget, today: day(today))
    }

    // MARK: - Counting

    @Test func nothingMarkedIsNoStreak() {
        let progress = progress(marked: [], target: 3, today: 1)

        #expect(progress.count == 0)
        #expect(progress.nextDue == nil)
        #expect(!progress.isMarkedToday)
    }

    @Test func aNewStreakCountsFromItsFirstDay() {
        #expect(progress(marked: [1], target: 3, today: 1).count == 1)
        #expect(progress(marked: [1, 2], target: 3, today: 2).count == 2)
        #expect(progress(marked: [1, 2, 3], target: 3, today: 3).count == 3)
    }

    @Test func daysAboveTheTargetCountToo() {
        #expect(progress(marked: [1, 2, 3, 4], target: 3, today: 4).count == 4)
    }

    @Test func restDaysLeaveTheCountAlone() {
        for today in 5...8 {
            #expect(progress(marked: [1, 2, 3, 4], target: 3, today: today).count == 4)
        }
    }

    @Test func marksAfterTodayAreIgnored() {
        #expect(progress(marked: [1, 2, 3], target: 3, today: 2).count == 2)
    }

    // MARK: - Three days a week

    @Test func fourDaysInARowAllowFourRestDays() {
        let progress = progress(marked: [1, 2, 3, 4], target: 3, today: 4)

        #expect(progress.isMarkedToday)
        #expect(progress.nextDue == day(9))
    }

    @Test func theDueDayCanStillBeMarked() {
        let unmarked = progress(marked: [1, 2, 3, 4], target: 3, today: 9)

        #expect(unmarked.count == 4)
        #expect(unmarked.nextDue == day(9))
        #expect(progress(marked: [1, 2, 3, 4, 9], target: 3, today: 9).count == 5)
    }

    @Test func missingTheDueDayBreaksTheStreak() {
        let progress = progress(marked: [1, 2, 3, 4], target: 3, today: 10)

        #expect(progress.count == 0)
        #expect(progress.nextDue == nil)
    }

    @Test func usingEveryRestDayLeavesNoneForTheNextTwoDays() {
        #expect(progress(marked: [1, 2, 3, 4, 9], target: 3, today: 9).nextDue == day(10))
        #expect(progress(marked: [1, 2, 3, 4, 9, 10], target: 3, today: 10).nextDue == day(11))
        #expect(progress(marked: [1, 2, 3, 4, 9, 10, 11], target: 3, today: 11).nextDue == day(16))
    }

    @Test func mondayWednesdayFridayIsDueTheNextMonday() {
        #expect(progress(marked: [1, 3, 5], target: 3, today: 5).nextDue == day(8))
        #expect(progress(marked: [1, 3, 5, 8], target: 3, today: 8).count == 4)
        #expect(progress(marked: [1, 3, 5, 9], target: 3, today: 9).count == 1)
    }

    @Test func oneDayInEveryFiveIsNotEnough() {
        #expect(progress(marked: [1, 6], target: 3, today: 7).count == 2)
        #expect(progress(marked: [1, 6], target: 3, today: 8).count == 0)
    }

    /// Every way to mark 12 days that begin with a marked one.
    @Test func aStreakLastsExactlyWhileEverySevenDaysHoldTheTarget() {
        let length = 12
        for pattern in 0..<(1 << (length - 1)) {
            let marked = [1] + (2...length).filter { pattern & (1 << ($0 - 2)) != 0 }
            let everyStretchHolds = (1...(length - 6)).allSatisfy { start in
                marked.count { (start...(start + 6)).contains($0) } >= 3
            }
            let isUnbroken = progress(marked: marked, target: 3, today: length + 1).count == marked.count

            #expect(isUnbroken == everyStretchHolds, "\(marked)")
        }
    }

    // MARK: - Other targets

    @Test func aDailyStreakBreaksOnTheFirstMissedDay() {
        #expect(progress(marked: [1, 2], target: 7, today: 3).count == 2)
        #expect(progress(marked: [1, 2], target: 7, today: 3).nextDue == day(3))
        #expect(progress(marked: [1, 2], target: 7, today: 4).count == 0)
    }

    @Test func onceAWeekIsDueAWeekLater() {
        #expect(progress(marked: [1], target: 1, today: 1).nextDue == day(8))
        #expect(progress(marked: [1], target: 1, today: 8).count == 1)
        #expect(progress(marked: [1], target: 1, today: 9).count == 0)
    }

    // MARK: - Starting out and starting over

    @Test func aFirstWeekThatCanNoLongerReachTheTargetBreaks() {
        #expect(progress(marked: [1], target: 3, today: 1).nextDue == day(6))
        #expect(progress(marked: [1], target: 3, today: 6).count == 1)
        #expect(progress(marked: [1], target: 3, today: 7).count == 0)
    }

    @Test func markingAfterABreakStartsAgainAtOne() {
        let progress = progress(marked: [1, 2, 3, 4, 10], target: 3, today: 10)

        #expect(progress.count == 1)
        #expect(progress.nextDue == day(15))
    }

    @Test func fillingInAForgottenDayRepairsTheStreak() {
        #expect(progress(marked: [1, 2, 3, 4, 10, 11], target: 3, today: 11).count == 2)
        #expect(progress(marked: [1, 2, 3, 4, 9, 10, 11], target: 3, today: 11).count == 7)
    }

    // MARK: - Changing the target

    @Test func raisingTheTargetKeepsWhatWasEarnedUnderTheOldOne() {
        let marked = [1, 3, 5, 8, 10, 12]

        #expect(progress(marked: marked, target: 3, changes: [13: 5], today: 13).count == 6)
        #expect(progress(marked: marked, target: 5, today: 13).count == 3)
    }

    @Test func aRaisedTargetAppliesToTheDaysFromTheChange() {
        let marked = [1, 3, 5, 8, 10, 12]

        #expect(progress(marked: marked, target: 3, today: 13).nextDue == day(15))
        #expect(progress(marked: marked, target: 3, changes: [12: 6], today: 13).nextDue == day(14))
    }

    @Test func loweringTheTargetDoesNotBringBackABrokenStreak() {
        #expect(progress(marked: [1, 2, 3, 4], target: 7, changes: [6: 1], today: 6).count == 0)
    }
}
