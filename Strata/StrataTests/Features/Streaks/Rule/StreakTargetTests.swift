//
//  StreakTargetTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct StreakTargetTests {
    private let start = CalendarDate("2027-01-01")!
    private let changeDay = CalendarDate("2027-03-01")!

    private func target(changingTo daysPerWeek: Int) -> StreakTarget {
        var target = StreakTarget(daysPerWeek: 3, from: start)
        target.change(to: daysPerWeek, from: changeDay)
        return target
    }

    @Test func aChangeAppliesFromItsDayOn() {
        let target = target(changingTo: 5)

        #expect(target.value(on: changeDay.adding(days: -1)) == 3)
        #expect(target.value(on: changeDay) == 5)
        #expect(target.value(on: changeDay.adding(days: 30)) == 5)
    }

    @Test func daysBeforeTheStreakWasMadeUseItsFirstTarget() {
        #expect(target(changingTo: 5).value(on: start.adding(days: -10)) == 3)
    }

    @Test func theRestOfTheWeekMayGoUnmarked() {
        #expect(StreakTarget(daysPerWeek: 3, from: start).restDaysAllowed(from: start) == 4)
        #expect(StreakTarget(daysPerWeek: 7, from: start).restDaysAllowed(from: start) == 0)
    }

    @Test func changingTwiceInADayKeepsTheLastChange() {
        var target = target(changingTo: 5)
        target.change(to: 6, from: changeDay)

        #expect(target.entries.map(\.daysPerWeek) == [3, 6])
    }

    @Test func changingBackTheSameDayLeavesNoChange() {
        var target = target(changingTo: 5)
        target.change(to: 3, from: changeDay)

        #expect(target == StreakTarget(daysPerWeek: 3, from: start))
    }

    @Test func changingOnTheFirstDayReplacesTheFirstTarget() {
        var target = StreakTarget(daysPerWeek: 3, from: start)
        target.change(to: 4, from: start)

        #expect(target == StreakTarget(daysPerWeek: 4, from: start))
    }

    // MARK: - Stored form

    @Test func isStoredAsAListAndReadBack() throws {
        let target = target(changingTo: 5)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let json = try encoder.encode(target)

        #expect(String(decoding: json, as: UTF8.self) == #"[{"days_per_week":3,"start_date":"2027-01-01"},{"days_per_week":5,"start_date":"2027-03-01"}]"#)
        #expect(try JSONDecoder().decode(StreakTarget.self, from: json) == target)
    }

    @Test(arguments: [
        "[]",
        #"[{"days_per_week":0,"start_date":"2027-01-01"}]"#,
        #"[{"days_per_week":8,"start_date":"2027-01-01"}]"#,
        #"[{"days_per_week":3,"start_date":"2027-01-01"},{"days_per_week":4,"start_date":"2027-01-01"}]"#,
    ])
    func rejectsAnInvalidList(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(StreakTarget.self, from: Data(json.utf8))
        }
    }
}
