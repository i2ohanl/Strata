//
//  SlashCommandTests.swift
//  StrataTests
//

import Testing
@testable import Strata

@MainActor
struct SlashCommandTests {

    /// A bare "/" offers everything; what follows filters by the start of
    /// a name — the title or a short one — ignoring case.
    @Test func matchesByNamePrefix() {
        #expect(SlashCommand.matching("") == [.text, .header2, .todo])
        #expect(SlashCommand.matching("to") == [.todo])
        #expect(SlashCommand.matching("TODO") == [.todo])
        #expect(SlashCommand.matching("h2") == [.header2])
        #expect(SlashCommand.matching("heading 2") == [.header2])
        #expect(SlashCommand.matching("te") == [.text])
        #expect(SlashCommand.matching("xyz") == [])
    }

    @Test func emptyPayloadsAreTheirTypes() {
        #expect(SlashCommand.text.emptyPayload == .text(TextContent(text: "")))
        #expect(SlashCommand.header2.emptyPayload == .header2(Header2Content(text: "")))
        #expect(SlashCommand.todo.emptyPayload == .todo(TodoContent(text: "")))
    }
}
