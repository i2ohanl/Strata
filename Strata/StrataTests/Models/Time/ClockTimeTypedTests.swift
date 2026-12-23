//
//  ClockTimeTypedTests.swift
//  StrataTests
//

import Testing
@testable import Strata

struct ClockTimeTypedTests {
    @Test(arguments: [
        ("17:00", "17:00"), ("1700", "17:00"), ("09:30", "09:30"), ("0930", "09:30"),
        (" 08:05 ", "08:05"), ("00:00", "00:00"), ("2359", "23:59"),
    ])
    func readsFourDigitTimes(typed: String, stored: String) {
        #expect(ClockTime(typed: typed)?.description == stored)
    }

    @Test(arguments: [
        "", " ", "9", "17", "930", "9:30", "12:5", "24:00", "2500", "12:60", "1260",
        "7pm", "9:30am", "ab", "1:2:3", "12345", ":30", ":300", "-1", "-100",
    ])
    func rejectsTheRest(typed: String) {
        #expect(ClockTime(typed: typed) == nil)
    }

    @Test(arguments: ["7pm", "25:00", "14:00", "1400"])
    func readsNothingUntilTheTimeIsComplete(typed: String) {
        for length in 1..<typed.count {
            #expect(ClockTime(typed: String(typed.prefix(length))) == nil)
        }
    }
}
