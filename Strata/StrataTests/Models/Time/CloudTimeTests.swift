//
//  CloudTimeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct CloudTimeTests {

    /// §4: clouds are always placed, so there is no unplaced form to decode.
    @Test func roundTripsThePlacedStorageForm() throws {
        let json = """
            {
                "start_date": "2026-09-14",
                "start_time": "09:00",
                "end_date":   "2026-09-14",
                "end_time":   "17:00",
                "timezone":   "Australia/Melbourne"
            }
            """

        let time = try JSONDecoder().decode(CloudTime.self, from: Data(json.utf8))

        #expect(time.startTime.description == "09:00")
        #expect(time.endTime.description == "17:00")
        #expect(try encodedKeys(time) ==
                ["start_date", "start_time", "end_date", "end_time", "timezone"])
    }
}
