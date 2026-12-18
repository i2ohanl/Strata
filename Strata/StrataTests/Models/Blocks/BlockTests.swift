//
//  BlockTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct BlockTests {

    private func makeEvent() throws -> Block {
        Block(
            ownerID: UUID(),
            payload: .event(
                .unplaced(startDate: try #require(CalendarDate("2026-09-14")), durationMinutes: 30),
                EventContent(title: "Standup")),
            updatedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func reportsItsTypeFromItsPayload() throws {
        #expect(try makeEvent().type == .event)
        #expect(Block(ownerID: UUID(), payload: .todo(TodoContent(text: "milk")),
                      updatedAt: Date()).type == .todo)
    }

    @Test func isTopLevelAndLiveByDefault() throws {
        let block = try makeEvent()

        #expect(block.parentID == nil)
        #expect(block.children.isEmpty)
        #expect(block.deletedAt == nil)
        #expect(block.archivedAt == nil)
    }

    @Test func everyPayloadMapsToADistinctType() throws {
        let date = try #require(CalendarDate("2026-09-14"))
        let time = try #require(ClockTime("10:00"))
        let zone = try #require(TimeZoneID("Australia/Melbourne"))

        let payloads: [BlockPayload] = [
            .event(.unplaced(startDate: date, durationMinutes: 30), EventContent(title: "e")),
            .task(.unplaced(date: date), TaskContent(title: "t")),
            .cloud(CloudTime(startDate: date, startTime: time, endDate: date,
                             endTime: time, timezone: zone), CloudContent(title: "c")),
            .note(NoteContent(title: "n")),
            .todo(TodoContent(text: "d")),
            .text(TextContent(text: "x")),
            .header2(Header2Content(text: "h")),
            .project(ProjectContent(title: "p")),
            .area(AreaContent(title: "a")),
        ]

        #expect(Set(payloads.map(\.type)) == Set(BlockType.allCases))
    }
}
