//
//  ClockTimeTypedTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct ClockTimeTypedTests {
    @Test(arguments: [
        ("17:00", "17:00"), ("9:30", "09:30"), ("09:30", "09:30"), ("0930", "09:30"),
        ("930", "09:30"), ("9", "09:00"), ("17", "17:00"), (" 8:05 ", "08:05"), ("0:00", "00:00"),
    ])
    func readsWhatPeopleType(typed: String, stored: String) {
        #expect(ClockTime(typed: typed)?.description == stored)
    }

    @Test(arguments: ["", " ", "24:00", "12:60", "12:5", "ab", "9am", "1:2:3", "12345", ":30", "-1"])
    func rejectsTheRest(typed: String) {
        #expect(ClockTime(typed: typed) == nil)
    }
}
