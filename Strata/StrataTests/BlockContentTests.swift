//
//  BlockContentTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct BlockContentTests {

    @Test func todoAndTaskDefaultToNotDone() {
        #expect(TodoContent(text: "milk").done == false)
        #expect(TaskContent(title: "call the dentist").done == false)
    }

    @Test func optionalContentFieldsAreOmittedWhenUnset() throws {
        #expect(try encodedKeys(EventContent(title: "Standup")) == ["title"])
        #expect(try encodedKeys(NoteContent(title: "Reading")) == ["title"])
    }

    @Test func contentRoundTripsThroughJSON() throws {
        let content = EventContent(
            title: "Standup",
            color: "#3B82F6",
            description: "daily",
            location: "Zoom")

        let data = try JSONEncoder().encode(content)
        #expect(try JSONDecoder().decode(EventContent.self, from: data) == content)
    }
}
