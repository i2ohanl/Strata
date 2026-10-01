//
//  TimeZoneIDTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct TimeZoneIDTests {

    @Test func acceptsAKnownIANAName() throws {
        let zone = try #require(TimeZoneID("Australia/Melbourne"))

        #expect(zone.identifier == "Australia/Melbourne")
        #expect(zone.timeZone != nil)
    }

    @Test func creationRejectsAnUnknownName() {
        #expect(TimeZoneID("Mars/Olympus_Mons") == nil)
        #expect(TimeZoneID("") == nil)
    }

    /// Asymmetric on purpose: zones get retired from the IANA database, and a
    /// strict decode would make old rows unreadable.
    @Test func decodingAcceptsAnUnknownNameButCannotResolveIt() throws {
        let data = Data(#""Mars/Olympus_Mons""#.utf8)

        let zone = try JSONDecoder().decode(TimeZoneID.self, from: data)
        #expect(zone.identifier == "Mars/Olympus_Mons")
        #expect(zone.timeZone == nil)
    }

    @Test func decodingRejectsAnEmptyIdentifier() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(TimeZoneID.self, from: Data(#""""#.utf8))
        }
    }

    @Test func currentResolves() {
        #expect(TimeZoneID.current.timeZone != nil)
    }
}
